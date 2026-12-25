"""
UCIe 3.0 Verification Agent - Phase 2: 3-Node Multi-Block & Multi-Bin LangGraph Pipeline.

Workflow:
    START -> parser_node -> generator_node -> validator_and_saver_node
                                 ^                       |
                                 |__ (retry / next_bin) _|
                                                         |
                                                    (all bins done) -> END
"""

import json
import logging
import re
from pathlib import Path
from typing import Optional, TypedDict

from dotenv import load_dotenv
from langchain_chroma import Chroma
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain_ollama import OllamaEmbeddings
from langgraph.graph import END, START, StateGraph
from pydantic import BaseModel, Field

# ---------------------------------------------------------------------------
# 1. Configuration & Logging
# ---------------------------------------------------------------------------
load_dotenv()

logging.basicConfig(
    level=logging.WARNING,
    format="%(asctime)s | %(levelname)s | %(message)s",
)
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

CHROMA_DIR = Path("./ucie_chroma_db")
COLLECTION_NAME = "ucie_spec_rules"
INPUT_DIR = Path("inputs")
OUTPUT_DIR = Path("outputs")

EMBEDDING_MODEL = "nomic-embed-text"
LLM_MODEL = "gemini-3.5-flash-lite"
RETRIEVER_TOP_K = 4

SV_KEYWORDS = {
    "inside", "dist", "solve", "before", "if", "else", "foreach",
    "soft", "unique", "with", "and", "or", "not", "true", "false",
}


# ---------------------------------------------------------------------------
# 2. Pydantic Schema (Structured Output for Gemini)
# ---------------------------------------------------------------------------
class ConstraintOutput(BaseModel):
    """Structured SystemVerilog constraint returned by the LLM."""

    constraint_name: str = Field(
        description="Unique valid SystemVerilog identifier for the constraint block, e.g., c_init_done_mpm."
    )
    sv_code: str = Field(
        description=(
            "Pure SystemVerilog constraint block code ONLY (starting with 'constraint ... { ... }'). "
            "Do NOT include markdown backticks or extra explanations."
        )
    )
    target_bin: str = Field(
        description="The uncovered coverage bin targeted by this constraint."
    )
    reasoning: str = Field(
        description="Brief technical justification citing the UCIe 3.0 spec rule and page number used."
    )


# ---------------------------------------------------------------------------
# 3. LangGraph State Definition
# ---------------------------------------------------------------------------
class AgentState(TypedDict):
    """Shared state passed across all nodes in the verification graph."""

    block_name: str
    sv_file_paths: list[str]
    cov_file_path: str
    rand_vars: list[str]
    enum_values: list[str]
    uncovered_bins: list[str]
    current_bin_index: int
    target_bin: str
    rag_context: str
    generated_constraint: Optional[dict]
    validation_errors: list[str]
    retry_count: int
    max_retries: int
    completed_results: list[dict]


# ---------------------------------------------------------------------------
# Helpers for SystemVerilog Parsing, Query Rewriting & Output Saving
# ---------------------------------------------------------------------------
def _strip_sv_comments(text: str) -> str:
    """Remove /* ... */ and // ... comments from SystemVerilog source."""
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return re.sub(r"//.*", "", text)


def _find_undeclared_identifiers(sv_code: str, allowed_symbols: set[str]) -> list[str]:
    """Return identifiers inside the constraint body that are not declared rand vars or enums."""
    first_brace = sv_code.find("{")
    last_brace = sv_code.rfind("}")
    if first_brace == -1 or last_brace <= first_brace:
        return []

    body = _strip_sv_comments(sv_code[first_brace + 1 : last_brace])
    # Strip SV sized/unsized literals (e.g., 5'b10111, 8'h03, 'hFF) and system calls (e.g., $countones)
    body = re.sub(r"(?:\b\d+)?'[sS]?[bBdDhHoO][0-9a-fA-F_xXzZ?]+", "", body)
    body = re.sub(r"\$\w+", "", body)

    tokens = re.findall(r"\b[a-zA-Z_]\w*\b", body)
    valid_set = allowed_symbols | SV_KEYWORDS
    return sorted({tok for tok in tokens if tok not in valid_set})


def _extract_uncovered_bins(cov_text: str) -> list[str]:
    """Extract uncovered bins from both simple reports and QuestaSim coverage reports."""
    # Format 1: Simple 'bin <name> : 0 hits'
    bins = list(dict.fromkeys(re.findall(r"bin\s+(\w+)\s*:\s*0\s+hits", cov_text)))
    if bins:
        return bins

    # Format 2: QuestaSim Condition Coverage FEC targets with ***0*** hits
    fec_misses = re.findall(
        r"Row\s+\d+:\s+\*\*\*0\*\*\*\s+([a-zA-Z0-9_()!~=<>\s-]+?)(?:\s{2,}|$)",
        cov_text,
    )
    cleaned = [re.sub(r"\W+", "_", item.strip()).strip("_") for item in fec_misses]
    # Filter out generic UVM macro/boilerplate noise
    ignored_tokens = ("name_0", "tmp_data", "uvm_object", "uvm_component")
    unique_fec = [
        b for b in dict.fromkeys(cleaned)
        if b and not any(tok in b for tok in ignored_tokens)
    ]
    if unique_fec:
        return unique_fec

    # Format 3: QuestaSim Covergroup bins with 0 hits
    cg_misses = re.findall(r"bin\s+(?:<[^>]+>|[\w\[\]]+)\s+0\s+\d+", cov_text)
    return list(dict.fromkeys(cg_misses))


def _save_block_outputs(state: AgentState, results: list[dict]) -> None:
    """Persist all generated constraints and summary JSON report for a block."""
    block_output_dir = OUTPUT_DIR / state["block_name"]
    block_output_dir.mkdir(parents=True, exist_ok=True)

    svh_path = block_output_dir / "ai_constraints.svh"
    json_path = block_output_dir / "ai_report.json"

    passed_results = [r for r in results if r["status"] == "PASSED"]
    failed_results = [r for r in results if r["status"] == "FAILED"]

    svh_sections = [
        "// Auto-generated by UCIe 3.0 Verification Agent\n"
        f"// Block: {state['block_name'].upper()} | "
        f"Passed: {len(passed_results)}/{len(results)} bins\n"
    ]
    for res in passed_results:
        svh_sections.append(
            f"// Target Bin: {res['target_bin']} (Constraint: {res['constraint_name']})\n"
            f"{res['sv_code']}\n"
        )

    svh_path.write_text("\n".join(svh_sections), encoding="utf-8")

    report_payload = {
        "block": state["block_name"],
        "total_uncovered_bins": len(state["uncovered_bins"]),
        "passed_bins": len(passed_results),
        "failed_bins": len(failed_results),
        "results": results,
    }
    json_path.write_text(json.dumps(report_payload, indent=2), encoding="utf-8")

    logger.info(
        "Block '%s' complete (%d/%d passed). Saved '%s' and '%s'.",
        state["block_name"].upper(),
        len(passed_results),
        len(results),
        svh_path,
        json_path,
    )


def rewrite_query(raw_query: str) -> str:
    """Fix typos and expand UCIe 3.0 / UVM bin abbreviations for better RAG retrieval."""
    prompt = (
        "You are a hardware verification search assistant. "
        "Infer the protocol or design (e.g., UCIe 3.0, Synchronous FIFO, AXI) from the signals and bin name, "
        "and rewrite the query to maximize retrieval from the loaded specification PDFs. "
        "Return ONLY the rewritten search query."
        "RULES:\n"
        "1. Fix spelling mistakes and expand compressed UVM coverage bin abbreviations "
        "(e.g., sb -> Sideband, mb -> Mainband, tx -> Transmitter, pm -> Power Management, "
        "slp -> Sleep, retrn -> PHYRETRAIN, to -> Timeout, latopt -> Latency-Optimized, "
        "mpm -> Management Port Message, ltsm -> Link Training State Machine (LTSM)).\n"
        "2. Stay STRICTLY within the asked hardware block/layer. Do NOT add unrelated layers "
        "(e.g., do not add Protocol Layer or D2D Adapter if the query is about Physical Layer, TX, or Sideband).\n"
        "3. Keep the rewritten query concise (max 15 words) using exact UCIe 3.0 spec terms "
        "(e.g., opcodes, msgcode, state transitions, exit conditions, flit formats).\n"
        "4. Return ONLY the rewritten query as a single plain-text line. No quotes, no markdown, no explanation.\n\n"
        f"Original query: {raw_query}"
    )
    try:
        llm = ChatGoogleGenerativeAI(model=LLM_MODEL, timeout=30, max_retries=2)
        response = llm.invoke(prompt)
        rewritten = (response.text or "").strip()
        logger.info("Query Rewriter | Raw: '%s' -> Rewritten: '%s'", raw_query, rewritten)
        return rewritten or raw_query
    except Exception as exc:
        logger.warning("Query Rewriter failed (%s); falling back to raw query.", exc)
        return raw_query    


# ---------------------------------------------------------------------------
# 4. Node 1: Parser (Regex Extraction)
# ---------------------------------------------------------------------------
def parser_node(state: AgentState) -> dict:
    """Parse SystemVerilog rand variables, enum literals, and uncovered coverage bins."""
    logger.info("--- [Node 1] Running Parser (Block: %s) ---", state["block_name"].upper())

    rand_vars: list[str] = []
    enum_values: list[str] = []

    for sv_path in state["sv_file_paths"]:
        clean_sv = _strip_sv_comments(Path(sv_path).read_text(encoding="utf-8"))

        # Extract all rand / randc variable names, including comma-separated declarations
        for decl in re.findall(
            r"\brandc?\s+(?:(?:unsigned|signed)\s+)?[a-zA-Z_]\w*\s*(?:\[[^\]]*\])?\s*([^;]+);",
            clean_sv,
        ):
            for var in decl.split(","):
                m = re.search(r"\b([a-zA-Z_]\w*)\s*(?:\[[^\]]*\])?\s*$", var.strip())
                if m:
                    rand_vars.append(m.group(1))

        # Extract enum literal names so the validator allows them inside constraints
        for enum_body in re.findall(r"\benum\b[^{;]*\{([^}]*)\}", clean_sv, flags=re.S):
            for entry in enum_body.split(","):
                match = re.match(r"\s*([a-zA-Z_]\w*)", entry)
                if match:
                    enum_values.append(match.group(1))

    rand_vars = list(dict.fromkeys(rand_vars))
    enum_values = list(dict.fromkeys(enum_values))

    if not rand_vars:
        raise ValueError(f"No 'rand' variables found in {state['sv_file_paths']}.")

    cov_text = Path(state["cov_file_path"]).read_text(encoding="utf-8", errors="ignore")
    uncovered_bins = _extract_uncovered_bins(cov_text)

    if not uncovered_bins:
        raise ValueError("No uncovered bins found in the coverage report.")

    logger.info("Found rand variables: %s", rand_vars)
    if enum_values:
        logger.info("Found enum literals: %s", enum_values)
    logger.info(
        "Found %d uncovered bin(s): %s | Starting with: '%s'",
        len(uncovered_bins),
        uncovered_bins,
        uncovered_bins[0],
    )

    return {
        "rand_vars": rand_vars,
        "enum_values": enum_values,
        "uncovered_bins": uncovered_bins,
        "current_bin_index": 0,
        "target_bin": uncovered_bins[0],
        "rag_context": "",
        "completed_results": [],
        "validation_errors": [],
        "retry_count": 0,
    }


# ---------------------------------------------------------------------------
# 5. Node 2: RAG Retrieval & Constraint Generator
# ---------------------------------------------------------------------------
def generator_node(state: AgentState) -> dict:
    """Retrieve UCIe spec rules from ChromaDB and generate a SystemVerilog constraint."""
    attempt = state["retry_count"] + 1
    block = state["block_name"]
    bin_idx = state["current_bin_index"] + 1
    total_bins = len(state["uncovered_bins"])

    logger.info(
        "--- [Node 2] Running RAG & Generator (Bin %d/%d: '%s' | Attempt %d) ---",
        bin_idx,
        total_bins,
        state["target_bin"],
        attempt,
    )

    # 1. Retrieve relevant spec chunks on the first attempt; reuse cached context on retries
    if state["retry_count"] == 0 or not state["rag_context"]:
        embeddings = OllamaEmbeddings(model=EMBEDDING_MODEL)
        vectorstore = Chroma(
            persist_directory=str(CHROMA_DIR),
            embedding_function=embeddings,
            collection_name=COLLECTION_NAME,
        )
        retriever = vectorstore.as_retriever(search_kwargs={"k": RETRIEVER_TOP_K})

        clean_bin = state["target_bin"].removesuffix("_bin").replace("_", " ")
        vars_hint = ", ".join(state["rand_vars"][:6])
        raw_query = f"hardware specification rules for {clean_bin} (signals: {vars_hint})"
        query = rewrite_query(raw_query)
        docs = retriever.invoke(f"search_query: {query}")   

        retrieved_pages = [doc.metadata.get("page", "N/A") for doc in docs]
        rag_context = "\n\n---\n\n".join(
            f"[Spec Page {doc.metadata.get('page', 'N/A')}]\n{doc.page_content}"
            for doc in docs
        )
        logger.info("Retrieved %d spec chunk(s) from pages: %s", len(docs), retrieved_pages)
    else:
        rag_context = state["rag_context"]
        logger.info("Reusing cached RAG context for retry attempt %d.", attempt)

    # 2. Build prompt (include enum literals & previous validation errors if any)
    enum_line = (
        f"Declared Enum Constants (optional if relevant): {state['enum_values']}\n"
        if state["enum_values"]
        else ""
    )

    error_feedback = ""
    if state["validation_errors"]:
        joined_errors = "\n- ".join(state["validation_errors"])
        error_feedback = (
            f"\nPrevious attempt failed validation with these errors:\n- {joined_errors}\n"
            "Fix all errors strictly in this attempt.\n"
        )

    prompt = f"""
You are a Senior UVM Hardware Verification Engineer working on UCIe 3.0 Logical PHY ({block.upper()} block).
Generate a valid SystemVerilog constraint block to hit the target uncovered coverage bin.

Target Uncovered Bin: {state['target_bin']}
Allowed 'rand' Variables (ONLY use variables from this list): {state['rand_vars']}
{enum_line}
UCIe 3.0 Spec Context:
{rag_context}
{error_feedback}
Requirements:
1. Write a clean SystemVerilog `constraint <unique_name> {{ ... }}` block (name it after the target bin).
2. ONLY reference variables from the Allowed 'rand' Variables list (never invent undeclared variables).
3. Strictly follow the UCIe 3.0 Spec Context above and cite the Spec Page number in your reasoning.
""".strip()

    # 3. Call Gemini with Pydantic Structured Output
    llm = ChatGoogleGenerativeAI(model=LLM_MODEL, timeout=30, max_retries=2)
    structured_llm = llm.with_structured_output(ConstraintOutput)
    result: ConstraintOutput = structured_llm.invoke(prompt)

    logger.info("Generated constraint: '%s'", result.constraint_name)

    return {
        "rag_context": rag_context,
        "generated_constraint": result.model_dump(),
    }


# ---------------------------------------------------------------------------
# 6. Node 3: Validator & Saver
# ---------------------------------------------------------------------------
def validator_and_saver_node(state: AgentState) -> dict:
    """Validate SystemVerilog syntax/variables, advance across bins, and save outputs."""
    logger.info("--- [Node 3] Running Validator & Saver (Bin: '%s') ---", state["target_bin"])

    constraint_data = state["generated_constraint"] or {}
    sv_code = constraint_data.get("sv_code", "").strip()
    rand_vars = state["rand_vars"]
    allowed_symbols = set(rand_vars) | set(state["enum_values"])

    errors: list[str] = []

    # 1. Syntax & variable validation
    if not sv_code.startswith("constraint "):
        errors.append("Code must start with the 'constraint <name>' keyword.")
    if sv_code.count("{") != sv_code.count("}") or "{" not in sv_code:
        errors.append("Unbalanced or missing curly braces '{ }'.")
    if ";" not in sv_code:
        errors.append("Missing semicolon ';' inside constraint body.")
    if not any(re.search(rf"\b{re.escape(var)}\b", sv_code) for var in rand_vars):
        errors.append(f"Constraint does not reference any valid rand variable from {rand_vars}.")

    undeclared = _find_undeclared_identifiers(sv_code, allowed_symbols)
    if undeclared:
        errors.append(
            f"Undeclared variable(s) found: {undeclared}. "
            f"ONLY use allowed rand variables {rand_vars}"
            + (f" or enum literals {state['enum_values']}." if state["enum_values"] else ".")
        )

    # 2. Retry same bin if validation failed and retries remain
    if errors:
        new_retry_count = state["retry_count"] + 1
        logger.warning(
            "Validation failed for '%s' (%d error(s), retry %d/%d): %s",
            state["target_bin"],
            len(errors),
            new_retry_count,
            state["max_retries"],
            errors,
        )
        if new_retry_count < state["max_retries"]:
            return {
                "validation_errors": errors,
                "retry_count": new_retry_count,
            }

        # Max retries reached for this bin -> record FAILED and advance
        logger.error(
            "Max retries (%d) reached for bin '%s'. Marking FAILED and continuing.",
            state["max_retries"],
            state["target_bin"],
        )
        bin_result = {
            "status": "FAILED",
            "target_bin": state["target_bin"],
            "attempts": new_retry_count,
            "constraint_name": constraint_data.get("constraint_name"),
            "reasoning": constraint_data.get("reasoning"),
            "sv_code": sv_code,
            "errors": errors,
        }
    else:
        logger.info("Validation PASSED for bin '%s'!", state["target_bin"])
        bin_result = {
            "status": "PASSED",
            "target_bin": state["target_bin"],
            "attempts": state["retry_count"] + 1,
            "constraint_name": constraint_data.get("constraint_name"),
            "reasoning": constraint_data.get("reasoning"),
            "sv_code": sv_code,
        }

    # 3. Record bin result and either move to next bin or save all outputs
    updated_results = [*state["completed_results"], bin_result]
    next_index = state["current_bin_index"] + 1

    if next_index < len(state["uncovered_bins"]):
        next_bin = state["uncovered_bins"][next_index]
        logger.info(
            "Advancing to next bin (%d/%d): '%s'",
            next_index + 1,
            len(state["uncovered_bins"]),
            next_bin,
        )
        return {
            "completed_results": updated_results,
            "current_bin_index": next_index,
            "target_bin": next_bin,
            "rag_context": "",
            "validation_errors": [],
            "retry_count": 0,
            "generated_constraint": None,
        }

    _save_block_outputs(state, updated_results)
    return {
        "completed_results": updated_results,
        "current_bin_index": next_index,
        "rag_context": "",
        "validation_errors": [],
        "retry_count": 0,
    }


# ---------------------------------------------------------------------------
# 7. Conditional Router (Retry & Multi-Bin Loop Logic)
# ---------------------------------------------------------------------------
def should_continue(state: AgentState) -> str:
    """Route to retry current bin, advance to next uncovered bin, or finish."""
    if state["validation_errors"]:
        logger.info("Routing back to generator for retry...")
        return "retry"
    if state["current_bin_index"] < len(state["uncovered_bins"]):
        return "next_bin"
    return "done"


# ---------------------------------------------------------------------------
# 8. Build & Run the Graph
# ---------------------------------------------------------------------------
def build_graph():
    """Compile the 3-node cyclic LangGraph workflow."""
    workflow = StateGraph(AgentState)

    workflow.add_node("parser", parser_node)
    workflow.add_node("generator", generator_node)
    workflow.add_node("validator", validator_and_saver_node)

    workflow.add_edge(START, "parser")
    workflow.add_edge("parser", "generator")
    workflow.add_edge("generator", "validator")

    workflow.add_conditional_edges(
        "validator",
        should_continue,
        {
            "retry": "generator",
            "next_bin": "generator",
            "done": END,
        },
    )

    return workflow.compile()


def main() -> None:
    app = build_graph()

    if not INPUT_DIR.exists():
        raise FileNotFoundError(f"Input directory '{INPUT_DIR}' not found.")

    sv_files = sorted(str(p) for p in INPUT_DIR.glob("*.sv"))
    cov_files = sorted(INPUT_DIR.glob("*.txt"))

    if not sv_files or not cov_files:
        raise FileNotFoundError(
            f"Put your .sv files and coverage .txt file(s) directly inside '{INPUT_DIR}'."
        )

    for cov_file in cov_files:
        block_name = cov_file.stem
        logger.info("==========================================")
        logger.info("Starting Verification Pipeline for: %s (%d .sv file(s))", block_name.upper(), len(sv_files))
        logger.info("==========================================")

        initial_state: AgentState = {
            "block_name": block_name,
            "sv_file_paths": sv_files,
            "cov_file_path": str(cov_file),
            "rand_vars": [],
            "enum_values": [],
            "uncovered_bins": [],
            "current_bin_index": 0,
            "target_bin": "",
            "rag_context": "",
            "generated_constraint": None,
            "validation_errors": [],
            "retry_count": 0,
            "max_retries": 3,
            "completed_results": [],
        }

        try:
            app.invoke(initial_state, config={"recursion_limit": 100})
        except Exception as exc:
            logger.error("Pipeline failed for '%s': %s", block_name, exc)

if __name__ == "__main__":
    main()