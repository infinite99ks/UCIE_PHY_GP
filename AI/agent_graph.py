"""
UCIe 3.0 Verification Agent - Phase 2 (Enhanced):
4-Node Multi-Block, Multi-Class & Multi-Bin LangGraph Pipeline
(Parser -> Generator -> Validator -> Resolver) with Rate-Limit Protection,
Incremental Saving, Smart SHA-256 Resume, Per-Class Isolation, Covergroup Bin
Parsing, `dist` Weight Patching, and Strict SystemVerilog Validation.

Folder layout (one folder per design block, processed one after another):
    inputs/tx/          .sv/.svh files + coverage .txt report(s) of the TX block
    inputs/sideband/    .sv/.svh files + coverage .txt report(s) of the Sideband block
    outputs/<block>/<report name>/    results of each block, never mixed
A block folder that is empty or incomplete is skipped.

Optional but useful .sv/.svh files: the coverage collector (what each bin means), and the sequences,
virtual sequences, and tests (which variables they fix, and which test covers a bin).

Result of each bin:
    CHECKED       a change that passed the static checks; it is not simulated yet
    NEEDS_TEST    only another test, a new sequence, or more seeds can cover it
    BLOCKED       a cross bin that waits for another uncovered bin, named in `blocked_by`
    NEEDS_REVIEW  the test of this report already sends it, so check the sampling
    SKIPPED       no useful change exists
    FAILED        no valid answer; it is tried again in the next run
RTL condition terms are listed apart, in `rtl_conditions`, because no constraint names them directly.
"""

import hashlib
import json
import logging
import os
import re
import sys
import time
from pathlib import Path
from typing import Literal, Optional, TypedDict

from dotenv import load_dotenv
from langchain_chroma import Chroma
from langchain_core.documents import Document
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
RESOLVER_MODEL = "gemini-3.6-flash"    
RETRIEVER_TOP_K = 4
MAX_EXACT_CHUNKS = 2          # Extra chunks that contain the exact name of the bin

# Rate-limit & Testing Controls
MAX_BINS: Optional[int] = None  # Set to a number, such as 5, for a short trial
RATE_LIMIT_DELAY_SEC = 9      # Delay between bins/retries to stay under 15 RPM
RECURSION_MARGIN = 10         # Extra steps on top of the computed worst case

WEIGHT_STEP = 2               # A raised weight is multiplied by this; run again to raise it further
COMMON_SHARE = 0.5            # A value with this share of its dist is common already, so it is not raised
PIPELINE_VERSION = "12"        # Change this when prompts or rules change, to ignore old checkpoints

SERVICE_RETRY_DELAY_SEC = 60  # Longer wait after a service error, so per-minute quotas can reset
MAX_SERVICE_FAILURES = 3      # After this many bins in a row without an answer, stop asking Gemini in this run

MIN_QUOTE_WORDS = 5           # Shorter spec quotes can match almost any page, so they prove nothing

# The mode of a decision gives the status of its bin
MODE_STATUS = {
    "patch": "CHECKED", "new": "CHECKED", "test": "NEEDS_TEST",
    "blocked": "BLOCKED", "review": "NEEDS_REVIEW", "skip": "SKIPPED",
}
RESULT_STATUSES = (*dict.fromkeys(MODE_STATUS.values()), "FAILED")

SV_KEYWORDS = {
    "inside", "dist", "solve", "before", "if", "else", "foreach",
    "soft", "unique", "with", "and", "or", "not", "true", "false",
    "default", "int", "bit", "logic", "signed", "unsigned", "size", "sum",
}


class SkipBlock(Exception):
    """This block has nothing to run on; the other blocks can continue."""


class ServiceUnavailable(Exception):
    """Gemini, Ollama, or ChromaDB is not usable; finished bins are saved."""


# ---------------------------------------------------------------------------
# 2. Pydantic Schema (Structured Output for Gemini)
# ---------------------------------------------------------------------------
class WeightChange(BaseModel):
    """One item to raise inside an existing hand-written `dist`. Python computes the new weight."""

    dist_id: str = Field(description="Exact dist id from the patchable list, e.g., c_my_dist#1.")
    item: str = Field(description="Exact item inside that dist whose weight changes.")
    old_weight: int = Field(description="Current weight, copied from the patchable list.")
    reason: str = Field(description="Why this item helps hit the target bin. Do NOT write a new weight here.")


class ConstraintOutput(BaseModel):
    """The decision of Gemini about one uncovered bin."""

    mode: Literal["patch", "new", "blocked", "test", "review", "skip"] = Field(
        description=(
            "'patch' = raise weights in an existing dist (fill weight_changes). "
            "'new' = write a new constraint block (fill sv_code). "
            "'blocked' = a cross bin waits for another bin (fill blocked_by). "
            "'test' = a test or a sequence must cover it, not a constraint (fill tests if one fits). "
            "'review' = the stimulus is sent already, so the testbench needs a check. "
            "'skip' = nothing in this testbench can hit it."
        )
    )
    tests: list[str] = Field(
        default_factory=list, description="Mode 'test' only: existing tests to run. Empty if no listed test fits."
    )
    blocked_by: list[str] = Field(
        default_factory=list, description="Mode 'blocked' only: full names of the uncovered bins that must be hit first."
    )
    weight_changes: list[WeightChange] = Field(
        description="Weight edits for mode 'patch'. Empty list for the other modes."
    )

    target_class: str = Field(
        description=(
            "Exact SystemVerilog class name this constraint belongs to "
            "(one of the listed classes). NEVER mix variables from two classes. Empty if the mode writes no constraint."
        )
    )
    constraint_name: str = Field(
        description="Unique valid SystemVerilog identifier for the constraint block, e.g., c_my_target_bin."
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
        description="Brief technical justification. Do NOT write page numbers here; use spec_quotes instead."
    )
    spec_quotes: list[str] = Field(
        default_factory=list,  # a missing list must not fail the bin: it only means "no spec page"
        description=(
            "Sentences copied word for word from the Reference Context that talk about this exact bin "
            "(its signal, state, or value). Empty list if no part of the context is about it."
        )
    )


class ResolvedClassConstraint(BaseModel):
    """Conflict-free merged SystemVerilog constraint(s) for a single class."""

    merged_sv_code: str = Field(
        description=(
            "Pure SystemVerilog constraint block(s) ONLY (starting with 'constraint ... { ... }'). "
            "Merge all conflicting per-bin constraints on the same variable into a single `dist` "
            "constraint compatible with existing hard constraints. Do NOT include markdown backticks."
        )
    )
    resolution_summary: str = Field(
        description="Brief explanation of which conflicts were detected and how they were merged."
    )


# ---------------------------------------------------------------------------
# 3. LangGraph State Definition
# ---------------------------------------------------------------------------
class AgentState(TypedDict):
    """Shared state passed across all nodes in the verification graph."""

    block_name: str
    sv_file_paths: list[str]
    cov_file_path: str
    input_fingerprint: str
    rand_vars: list[str]
    class_rand_vars: dict[str, dict[str, str]]  # {class: {variable: type}}
    class_hard_constraints: dict[str, list[str]]
    class_soft_constraints: dict[str, list[str]]
    class_dists: dict[str, list[dict]]
    bin_dist_hints: dict[str, list[str]]
    coverpoints: dict[str, dict]
    class_known_symbols: dict[str, list[str]]
    class_files: dict[str, str]
    enum_groups: dict[str, dict[str, Optional[int]]]  # {type: {literal: value}}
    enum_values: list[str]
    sequences: dict[str, dict]
    bin_covered: dict[str, bool]  # every coverpoint bin of the report, except cross bins
    rtl_conditions: list[dict]
    ran_tests: list[str]  # tests that made the report
    uncovered_bins: list[str]
    not_decided_count: int  # uncovered bins that MAX_BINS left out
    report_warnings: list[str]
    current_bin_index: int
    target_bin: str
    rag_context: str
    rag_chunks: list[dict]
    generated_constraint: Optional[dict]
    validation_errors: list[str]
    retry_count: int
    rejected_answers: list[dict]  # answers of Gemini for this bin that failed the checks
    max_retries: int
    completed_results: list[dict]


# ---------------------------------------------------------------------------
# Helpers for SystemVerilog Parsing, Fingerprinting, Query Rewriting & Saving
# ---------------------------------------------------------------------------
def _read_text(path: Path) -> tuple[str, str]:
    """Return (text, encoding). Handles UTF-8 and the UTF-16 files that PowerShell `>` creates."""
    raw = path.read_bytes()
    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):
        encoding = "utf-16"
    elif raw.startswith(b"\xef\xbb\xbf"):
        encoding = "utf-8-sig"
    else:
        encoding = "utf-8"
    # surrogateescape keeps unknown bytes, so a patched file can be written back unchanged
    errors = "replace" if encoding == "utf-16" else "surrogateescape"
    return raw.decode(encoding, errors=errors), encoding


def _write_text(path: Path, text: str) -> None:
    """Write through a temporary file, so an interrupted run never leaves a half-written file."""
    temp_path = path.with_name(path.name + ".tmp")
    temp_path.write_text(text, encoding="utf-8", errors="replace")
    os.replace(temp_path, path)


def _update_report(json_path: Path, key: str, value: dict) -> None:
    """Add one section to an existing ai_report.json."""
    report = json.loads(json_path.read_text(encoding="utf-8"))
    report[key] = value
    _write_text(json_path, json.dumps(report, indent=2))


def _archive_old_outputs(block_output_dir: Path) -> None:
    """Move results of older inputs aside, so they are never mixed with the new ones."""
    archive_dir = block_output_dir.with_name(f"{block_output_dir.name}_old_{time.strftime('%Y%m%d_%H%M%S')}")
    try:
        os.replace(block_output_dir, archive_dir)
        logger.info("Old results were moved to '%s'.", archive_dir)
    except OSError as exc:
        logger.warning(
            "Could not move the old results (%s). '%s' may contain files from an older run.", exc, block_output_dir
        )


def _load_checkpoint(report_path: Path, fingerprint: str) -> list[dict]:
    """Return the finished results of an earlier run, or an empty list if they cannot be used."""
    if not report_path.exists():
        return []
    try:
        saved = json.loads(report_path.read_text(encoding="utf-8"))
        if saved.get("input_fingerprint") != fingerprint:
            logger.info("Inputs, models, or pipeline version changed! Ignoring old checkpoint and starting fresh.")
            _archive_old_outputs(report_path.parent)
            return []
        # FAILED bins, and bins that Gemini could not answer because of a service, are attempted again
        finished = [r for r in saved["results"] if r["status"] != "FAILED" and not r.get("service_error")]
        for res in finished:
            # Every field used later must exist, otherwise the report is damaged
            _ = (res["target_bin"], res["target_class"], res["sv_code"], res["constraint_name"])
            if res.get("mode") == "patch":
                _ = [(ch["dist_id"], ch["item"], ch["new_weight"]) for ch in res["weight_changes"]]
        return list({r["target_bin"]: r for r in finished}.values())
    except Exception as exc:
        logger.warning("The saved report is damaged (%s: %s); starting fresh.", type(exc).__name__, exc)
        _archive_old_outputs(report_path.parent)
        return []


def _strip_sv_comments(text: str) -> str:
    """Blank out comments with spaces, so every remaining character keeps its position."""
    return re.sub(
        r"/\*.*?\*/|//[^\n]*",
        lambda m: re.sub(r"[^\n]", " ", m.group(0)),
        text,
        flags=re.S,
    )


def _find_matching_brace(text: str, open_idx: int) -> int:
    """Return the index of the '}' that closes the '{' at open_idx, or -1."""
    depth = 0
    for i in range(open_idx, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return i
    return -1


def _parse_dist_items(text: str, start: int, end: int) -> list[dict]:
    """Split text[start:end] on top-level commas into {item, op, weight, span} entries."""
    pieces, depth, piece_start = [], 0, start
    for i in range(start, end):
        if text[i] in "{[(":
            depth += 1
        elif text[i] in "}])":
            depth -= 1
        elif text[i] == "," and depth == 0:
            pieces.append((piece_start, i))
            piece_start = i + 1
    pieces.append((piece_start, end))

    items: list[dict] = []
    for p_start, p_end in pieces:
        m = re.match(r"\s*(.+?)\s*(:=|:/)\s*(.+?)\s*$", text[p_start:p_end], flags=re.S)
        if m:
            weight = m.group(3)
            items.append({
                "item": " ".join(m.group(1).split()),
                "op": m.group(2),
                "weight": int(weight) if weight.isdigit() else None,  # None = not a plain number
                "span": (p_start + m.start(3), p_start + m.end(3)),
            })
    return items


def _parse_dists(text: str, start: int, end: int, constraint_name: str) -> list[dict]:
    """Find every `dist` in a constraint body with its variable, conditions, and weights."""
    dists: list[dict] = []
    conditions: list[str] = []
    segment = start  # start of the current statement
    i = start
    while i < end:
        ch = text[i]
        if ch == ";":
            segment = i + 1
        elif ch == "}":
            if conditions:
                conditions.pop()
            segment = i + 1
        elif ch == "{":
            head = " ".join(text[segment:i].split())
            if not head or re.search(r"(\)|\belse|->)$", head):
                conditions.append(head)  # opens an if / else / -> / foreach block
                segment = i + 1
            else:
                close = _find_matching_brace(text, i)  # value braces: inside, dist, {256{...}}
                m = re.search(r"(\S+) dist$", head)
                if m:
                    prefix = head[: m.start()].strip()
                    is_soft = bool(re.search(r"\bsoft\b", prefix))
                    prefix = re.sub(r"\s*\bsoft\b", "", prefix).removesuffix("->").strip()
                    dists.append({
                        "dist_id": f"{constraint_name}#{len(dists) + 1}",
                        "variable": m.group(1),
                        "soft": is_soft,
                        "condition": " && ".join(c for c in [*conditions, prefix] if c),
                        "items": _parse_dist_items(text, i + 1, close),
                    })
                i = close
        i += 1
    return dists


def _find_classes(sv_paths: list[str]) -> dict[str, dict]:
    """Locate every class: {name: {path, source, encoding, text, start, end, base, base_param}}."""
    classes: dict[str, dict] = {}
    header_re = re.compile(
        r"\bclass\s+(?:automatic\s+|static\s+)?([a-zA-Z_]\w*)\b"
        r"(?:\s*#\s*\([^)]*\))?(?:\s*extends\s+(?:\w+::)?(\w+)(?:\s*#\s*\(\s*(\w+))?)?"
    )
    for sv_path in sv_paths:
        source, encoding = _read_text(Path(sv_path))
        text = _strip_sv_comments(source)
        for m in header_re.finditer(text):
            if re.search(r"\btypedef\s+(?:virtual\s+)?$", text[: m.start()]):
                continue  # forward declaration: `typedef class x;`
            if m.group(1) in classes:
                logger.warning(
                    "Class '%s' is defined twice; using '%s' and ignoring the one in '%s'.",
                    m.group(1), classes[m.group(1)]["path"], sv_path,
                )
                continue
            end = re.compile(r"\bendclass\b").search(text, m.end())
            classes[m.group(1)] = {
                "path": sv_path,
                "source": source,
                "encoding": encoding,
                "text": text,
                "start": m.end(),
                "end": end.start() if end else len(text),
                "base": m.group(2) or "",
                "base_param": m.group(3) or "",
            }
    return classes


def _to_number(token: str, enum_numbers: dict[str, Optional[int]]) -> Optional[int]:
    """Return the value of a plain number, a sized literal (3'b101), or an enum literal."""
    token = token.strip().split("::")[-1]
    if m := re.fullmatch(r"\d*\s*'[sS]?([bBoOdDhH])\s*([0-9a-fA-F_]+)", token):
        try:
            return int(m.group(2).replace("_", ""), {"b": 2, "o": 8, "d": 10, "h": 16}[m.group(1).lower()])
        except ValueError:
            return None
    return int(token) if token.isdigit() else enum_numbers.get(token)


def _to_ranges(text: str, enum_numbers: dict[str, Optional[int]]) -> Optional[list[tuple[float, float]]]:
    """Turn `{1, [4:7], ENUM_X}` into [(1, 1), (4, 7), ...], or None if any part is not a known number."""
    ranges: list[tuple[float, float]] = []
    for part in text.strip().strip("{}").split(","):
        ends = part.strip().strip("[]").split(":") if "::" not in part else [part]
        numbers = [float("inf") if end.strip() == "$" else _to_number(end, enum_numbers) for end in ends]
        if len(numbers) > 2 or None in numbers:
            return None
        ranges.append((min(numbers), max(numbers)))
    return ranges


def _parse_enums(text: str) -> dict[str, dict[str, Optional[int]]]:
    """Return {enum name: {literal: value}}; a literal without a value is the previous one plus 1."""
    enums: dict[str, dict[str, Optional[int]]] = {}
    for body, name in re.findall(r"\benum\b[^{;]*\{([^}]*)\}\s*(\w*)", text):
        literals: dict[str, Optional[int]] = {}
        number: Optional[int] = -1
        for entry in body.split(","):
            if m := re.match(r"\s*([a-zA-Z_]\w*)\s*(?:=\s*(.+?)\s*$)?", entry, flags=re.S):
                number = _to_number(m.group(2), literals) if m.group(2) else None if number is None else number + 1
                literals[m.group(1)] = number
        if literals:
            enums[name] = literals
    return enums


def _class_chain(name: str, classes: dict[str, dict]) -> list[str]:
    """Return the class, its base, the base of its base, and so on. The last name can be outside the files."""
    chain = [name]
    while chain[-1] in classes and (base := classes[chain[-1]]["base"]) and base not in chain:
        chain.append(base)
    return chain


def _is_sequence(name: str, classes: dict[str, dict]) -> bool:
    return re.search(r"(?i)(sequence|seq)(_base|_library)?$", _class_chain(name, classes)[-1]) is not None


def _is_test(name: str, classes: dict[str, dict]) -> bool:
    return any("test" in base.lower() for base in _class_chain(name, classes)) and not _is_sequence(name, classes)


def _read_sequences(
    classes: dict[str, dict], item_vars: dict[str, dict[str, str]], enum_values: list[str]
) -> dict[str, dict]:
    """Read how the sequences and tests drive the items.

    fixed: {item class: variables that every randomize call sets with `==`}; a constraint cannot change them
    sent:  enum literals that at least one sequence names
    flows: {test: one flow per scenario}; a flow lists the literals of each started sequence, in order
    after: {literal: literals that every sequence always sends right after it, in an `if (x == literal)` block}
    """
    bodies = {name: info["text"][info["start"] : info["end"]] for name, info in classes.items()}
    chains = {name: _class_chain(name, classes) for name in classes}
    literals = set(enum_values)

    def handle_type(owner: str, handle: str) -> str:
        for name in chains[owner]:
            for m in re.finditer(rf"\b(\w+)\s+{handle}\s*[;,=)]", bodies.get(name, "")):
                if m.group(1) in classes:
                    return m.group(1)
            if handle == "req" and name in classes and classes[name]["base_param"] in classes:
                return classes[name]["base_param"]
        return ""

    # {(item class, variable): one entry per randomize call, True = the call sets it with ==}
    uses: dict[tuple[str, str], list[bool]] = {}
    call_re = re.compile(
        r"\b(?P<rand>\w+)\.randomize\s*(?:\((?P<args>[^()]*)\))?\s*(?:with\s*(?P<with>\{))?"
        r"|`uvm_(?:do|rand_send)\w*\s*\(\s*(?P<macro>\w+)[^{};]*?(?P<mwith>\{|\))"
    )
    for owner, body in bodies.items():
        for m in call_re.finditer(body):
            target = handle_type(owner, m["rand"] or m["macro"])
            if target not in item_vars:
                continue
            group = "with" if m["with"] else "mwith"
            block = body[m.start(group) + 1 : _find_matching_brace(body, m.start(group))] if m[group] == "{" else ""
            fixed: set[str] = set()
            for statement in block.split(";"):
                left = re.match(r"\s*(\{[^{}]*\}|[\w.]+)\s*==", statement)
                if left and not re.search(r"->|\|\|", statement):
                    fixed |= set(re.findall(r"\w+", left.group(1)))
            # `tr.x = value;` after the call replaces the random value
            handle = m["rand"] or m["macro"]
            after = re.split(rf"\b{handle}\.randomize\b", body[m.end() :])[0]
            fixed |= set(re.findall(rf";\s*{handle}\.(\w+)\s*=(?!=)", after))
            # randomize(a, b) changes only a and b
            changed = set(re.findall(r"\w+", m["args"] or "")) or set(item_vars[target])
            for var in changed & set(item_vars[target]):
                uses.setdefault((target, var), []).append(var in fixed)

    # Tasks, functions, and class-level lists such as `my_states[$] = {A, B};`
    method_re = r"\b(?:task|function)\b[^;]*?\b(\w+)\s*(?:\([^;]*?\))?\s*;(.*?)\bend(?:task|function)\b"
    members: dict[str, dict[str, str]] = {}
    for name, body in bodies.items():
        outside = re.sub(method_re, " ", body, flags=re.S)
        members[name] = dict(re.findall(r"\b(\w+)\s*\[[^\]]*\]\s*=\s*'?\{([^{}]*)\}", outside))
        members[name] |= dict(re.findall(method_re, body, flags=re.S))

    case_re = re.compile(r"\bcase\b\s*\([^)]*\)(.*?)\bendcase\b", flags=re.S)

    def split_case(body: str) -> dict[str, str]:
        parts = re.split(r"^\s*(\w+)\s*:(?!:)", body, flags=re.M)
        return dict(zip(parts[1::2], parts[2::2]))

    def walk(owner: str, member: str, label: str, active: tuple = ()) -> list[list[str]]:
        """Return the literals of each started sequence, following calls and start() in the order of the text."""
        home = next((name for name in chains[owner] if member in members.get(name, {})), "")
        if not home or (owner, member) in active:
            return []

        def pick_branch(m: re.Match) -> str:
            branches = split_case(m.group(1))
            return branches.get(label, branches.get("default", "")) if ".start" in m.group(1) else m.group(0)

        text = case_re.sub(pick_branch, members[home][member])
        text = re.sub(r"\bif\s*\([^()]*\)\s*begin(?:(?!\bbegin\b).)*?\breturn\b.*?\bend\b", " ", text, flags=re.S)
        text = re.sub(r"\bif\s*\([^()]*\)", " ", text)  # a compared value is not a sent value
        steps: list[list[str]] = [[]]
        for m in re.finditer(r"\b(\w+)(\.start\s*\()?", text):
            inner: list[list[str]] = []
            if m.group(2):
                if started := handle_type(owner, m.group(1)):
                    inner = walk(started, "body", label, (*active, (owner, member)))
                    steps += [*inner, []]
            elif m.group(1) in literals:
                steps[-1].append(m.group(1))
            elif m.group(1) != member:
                inner = walk(owner, m.group(1), label, (*active, (owner, member)))
                steps[-1] += inner[0] if inner else []
                steps += inner[1:]
        return [step for step in steps if step] or []

    def sent_after(owner: str) -> dict[str, set[str]]:
        """Read the `if (x == LITERAL) begin ... end` blocks of one sequence, without the parts that can be skipped."""
        result: dict[str, set[str]] = {}
        for m in re.finditer(r"\bif\s*\(([^()]*(?:==|\binside\b)[^()]*)\)\s*begin\b", bodies[owner]):
            if re.search(r"&&|\|\||!", m.group(1)):
                continue
            block, depth = "", 1
            for piece in re.split(r"(\bbegin\b|\bend\b)", bodies[owner][m.end() :]):
                depth += (piece == "begin") - (piece == "end")
                if depth == 0:
                    break
                block += piece
            skipped = r"\b(?:if|repeat)\s*\((?:[^()]|\([^()]*\))*\)\s*(?:begin\b.*\bend\b|[^;]*;)"
            words = re.findall(r"\w+", re.sub(skipped, " ", block, flags=re.S))
            values = literals & set(words)
            for word in words:
                values |= {lit for step in walk(owner, word, "") for lit in step}
            for lit in literals & set(re.findall(r"\w+", m.group(1))):
                result.setdefault(lit, set()).update(values - {lit})
        return result

    blocks = {name: sent_after(name) for name in classes if _is_sequence(name, classes)}
    after: dict[str, set[str]] = {}
    for lit in set().union(*blocks.values()):
        users = [found.get(lit) for name, found in blocks.items() if re.search(rf"\b{lit}\b", bodies[name])]
        if all(users):  # one sequence without such a block can still send the plain order
            after[lit] = set().union(*users)

    labels = {
        label
        for name in classes if _is_sequence(name, classes)
        for body in case_re.findall(bodies[name]) if ".start" in body
        for label in split_case(body)
    } - {"default"}
    flows: dict[str, list[list[list[str]]]] = {}
    for name in classes:
        if not _is_test(name, classes) or ".start" not in bodies[name]:
            continue
        chosen = sorted(labels & set(re.findall(r"\w+", bodies[name]))) or [""]
        phases = [member for member in members[name] if member.endswith("_phase")]
        flows[name] = [[step for phase in phases for step in walk(name, phase, label)] for label in chosen]

    return {
        "fixed": {
            cls: [var for var in cls_vars if uses.get((cls, var)) and all(uses[(cls, var)])]
            for cls, cls_vars in item_vars.items()
        },
        "sent": sorted(literals & {
            word for name in classes if _is_sequence(name, classes) for word in re.findall(r"\w+", bodies[name])
        }),
        "flows": flows,
        "after": after,
    }


def _parse_rand_vars(text: str, start: int, end: int) -> dict[str, str]:
    """Return {variable: type name} for all rand/randc declarations between two positions."""
    rand_vars: dict[str, str] = {}
    for m in re.compile(r"\brandc?\s+([^;]+);").finditer(text, start, end):
        decl = re.sub(r"\{[^{}]*\}", " ", m.group(1))         # inline enum { ... } bodies
        decl = re.sub(r"\[[^\]]*\]", " ", decl)              # packed and unpacked dimensions
        names = [re.sub(r"=.*", "", part, flags=re.S).split() for part in decl.split(",")]
        first = [w for w in names[0] if w not in {"local", "protected", "var", "const"}]
        if len(first) < 2:
            continue
        type_name = first[0].split("::")[-1]
        for words in [first, *names[1:]]:
            if words and re.fullmatch(r"[a-zA-Z_]\w*", words[-1]):
                rand_vars[words[-1]] = type_name
    return rand_vars


def _extract_constraints(clean_sv: str, start: int = 0, end: Optional[int] = None) -> list[dict]:
    """Extract every constraint block of any length, with nested braces and `soft`."""
    constraints: list[dict] = []
    end = len(clean_sv) if end is None else end
    for m in re.compile(r"\bconstraint\s+([a-zA-Z_]\w*)\s*\{").finditer(clean_sv, start, end):
        open_idx = m.end() - 1
        close_idx = _find_matching_brace(clean_sv, open_idx)
        if close_idx == -1:
            logger.warning("Constraint '%s' has unbalanced braces; skipped.", m.group(1))
            continue
        code = " ".join(clean_sv[m.start() : close_idx + 1].split())
        constraints.append({
            "name": m.group(1),
            "code": code,
            "has_soft": bool(re.search(r"\bsoft\b", code)),
            "dists": _parse_dists(clean_sv, open_idx + 1, close_idx, m.group(1)),
        })
    return constraints


def _compute_input_fingerprint(cov_file_path: str, sv_file_paths: list[str]) -> str:
    """Compute a SHA-256 fingerprint of the inputs, the models, and the pipeline version."""
    hasher = hashlib.sha256()
    hasher.update(f"{PIPELINE_VERSION}|{LLM_MODEL}|{RESOLVER_MODEL}|{WEIGHT_STEP}|{COMMON_SHARE}".encode("utf-8"))
    scripts = sorted(str(p) for p in Path(cov_file_path).parent.glob("*.do"))
    for path_str in [cov_file_path, *sorted(sv_file_paths), *scripts]:
        p = Path(path_str)
        hasher.update(p.name.encode("utf-8"))
        hasher.update(p.read_bytes())
    return hasher.hexdigest()


def _find_undeclared_identifiers(sv_code: str, allowed_symbols: set[str]) -> list[str]:
    """Return identifiers inside the constraint body that are not declared rand vars or enums."""
    sv_code = _strip_sv_comments(sv_code)
    first_brace = sv_code.find("{")
    last_brace = sv_code.rfind("}")
    if first_brace == -1 or last_brace <= first_brace:
        return []

    body = sv_code[first_brace + 1 : last_brace]
    # Strip SV sized/unsized literals (e.g., 5'b10111, 8'h03, 'hFF) and system calls (e.g., $countones)
    body = re.sub(r"(?:\b\d+)?'[sS]?[bBdDhHoO][0-9a-fA-F_xXzZ?]+", "", body)
    body = re.sub(r"\$\w+", "", body)
    body = re.sub(r"\bconstraint\s+\w+|\b\w+\s*::", "", body)  # more block names, and `pkg::` prefixes

    tokens = re.findall(r"\b[a-zA-Z_]\w*\b", body)
    valid_set = allowed_symbols | SV_KEYWORDS
    return sorted({tok for tok in tokens if tok not in valid_set})


def _read_covergroup_hits(cov_text: str) -> tuple[dict[str, tuple[int, int]], dict[str, bool]]:
    """Return {'<covergroup>.<coverpoint>.<bin>': (hits, goal)} and which of these bins are cross bins."""
    hits_by_bin: dict[str, tuple[int, int]] = {}
    is_cross: dict[str, bool] = {}
    covergroup = point = ""
    in_cross = False

    # A long name pushes its numbers to the next line, so \s+ may cross one line break
    line_re = re.compile(
        r"^[ \t]*(?:"
        r"TYPE[ \t]+(?P<type>\S+)"
        r"|Covergroup instance[ \t]+(?P<inst>\S+)"
        r"|(?P<kind>Coverpoint|Cross)[ \t]+(?P<point>\S+)"
        r"|bin[ \t]+(?P<bin>\S+)\s+(?P<hits>\d+)[ \t]+(?P<goal>\d+)[ \t]"
        r")",
        flags=re.M,
    )
    for m in line_re.finditer(cov_text):
        if m["type"] or m["inst"]:
            # TYPE and instance sections of the same covergroup share one name
            covergroup = re.split(r"/|::", m["type"] or m["inst"])[-1]
            point = ""
        elif m["kind"]:
            # Some report sections repeat the covergroup: rdi_cvg::cp_x is the same coverpoint as cp_x
            point, in_cross = m["point"].split("::")[-1], m["kind"] == "Cross"
        elif covergroup and point and not m["bin"].startswith("<"):  # <*,*> = auto cross bins
            name = f"{covergroup}.{point}.{m['bin']}"
            hits = max(int(m["hits"]), hits_by_bin.get(name, (0, 0))[0])
            hits_by_bin[name] = (hits, int(m["goal"]))
            is_cross[name] = in_cross
    return hits_by_bin, is_cross


def _extract_uncovered_bins(cov_text: str) -> list[str]:
    """Extract uncovered bins from simple reports and from QuestaSim covergroups."""
    # Format 1: Simple 'bin <name> : 0 hits'
    if bins := list(dict.fromkeys(re.findall(r"bin\s+(\w+)\s*:\s*0\s+hits", cov_text))):
        return bins
    # Format 2: QuestaSim covergroups (functional coverage)
    hits_by_bin, is_cross = _read_covergroup_hits(cov_text)
    bins = [name for name, (hits, goal) in hits_by_bin.items() if hits < goal]
    return sorted(bins, key=lambda name: is_cross[name])  # a cross bin needs its coverpoint bins first


def _find_unlisted_bins(cov_text: str) -> tuple[int, list[str]]:
    """Return how many automatic cross bins have no hit, and the illegal bins that were hit."""
    auto_cross: set[tuple[str, str]] = set()
    illegal: dict[str, int] = {}
    point = ""
    line_re = r"^[ \t]*(?:(?:Coverpoint|Cross)[ \t]+(\S+)|(illegal_bin|bin)[ \t]+(\S+)\s+(\d+)[ \t])"
    for new_point, kind, name, hits in re.findall(line_re, cov_text, flags=re.M):
        if new_point:
            point = new_point.split("::")[-1]
        elif kind == "illegal_bin" and int(hits):
            illegal[f"{point}.{name}"] = max(int(hits), illegal.get(f"{point}.{name}", 0))
        elif name.startswith("<") and not int(hits):
            auto_cross.add((point, name))
    return len(auto_cross), [f"{name} ({hits} hits)" for name, hits in illegal.items()]


def _extract_rtl_conditions(cov_text: str) -> list[dict]:
    """List the RTL condition and expression terms that were never hit, with the line of code they belong to."""
    line_re = re.compile(
        r"^(?:(?:Condition|Expression) Coverage for instance (?P<inst>\S+)"
        r"|(?:\s*File|=+ File:|\w+ Coverage for file) (?P<file>\S+)"
        r"|\s*Line\s+(?P<line>\d+) Item\s+\d+\s+(?P<code>.*\S)"
        r"|\s*Row\s+\d+:\s+\*\*\*0\*\*\*\s+(?P<term>\S.*?)(?:\s{2,}.*)?$)",
        flags=re.M,
    )
    found: dict[tuple, dict] = {}
    where = {"inst": "", "file": "", "line": "", "code": ""}
    for m in line_re.finditer(cov_text):
        where |= {key: value for key, value in m.groupdict().items() if key != "term" and value}
        if m["term"]:
            entry = {"file": where["file"], "line": where["line"], "condition": where["code"], "not_hit": m["term"]}
            # The same line in many instances (e.g., one per lane) is one entry
            term = found.setdefault(tuple(entry.values()), {**entry, "instances": []})
            if where["inst"]:  # a report by file names no instances
                term["instances"].append(where["inst"])
    return list(found.values())


def _name_tokens(name: str) -> list[str]:
    """Split a name into lower-case tokens without direction or coverpoint marks (i_x, x_o, cp_x, x_cp)."""
    marks = {"i", "o", "io", "cp", "cvp"}
    tokens = [t for t in re.split(r"[^a-z0-9]+", name.lower().replace("_", " ")) if t]
    if len(tokens) > 1 and tokens[0] in marks:
        tokens = tokens[1:]
    if len(tokens) > 1 and tokens[-1] in marks:
        tokens = tokens[:-1]
    return tokens


def _contains_tokens(outer: list[str], inner: list[str]) -> bool:
    """Return True if inner appears inside outer as a continuous run of tokens."""
    n = len(inner)
    return n > 0 and any(outer[i : i + n] == inner for i in range(len(outer) - n + 1))


def _parse_coverpoints(sv_file_paths: list[str]) -> dict[str, dict]:
    """Read what each coverpoint samples: {'<covergroup>.<coverpoint>': {'expr': ..., 'bins': {name: values}}}."""
    coverpoints: dict[str, dict] = {}
    for sv_path in sv_file_paths:
        text = _strip_sv_comments(_read_text(Path(sv_path))[0])
        for group in re.finditer(r"\bcovergroup\s+(\w+)(.*?)\bendgroup\b", text, flags=re.S):
            body = group.group(2)
            for m in re.finditer(r"(?:(\w+)\s*:\s*)?\b(?:coverpoint|cross)\s+([^{};]+?)\s*([{;])", body):
                expr = " ".join(re.split(r"\biff\b", m.group(2))[0].split())
                end = _find_matching_brace(body, m.start(3)) if m.group(3) == "{" else -1
                bins = re.findall(
                    r"\bbins\s+(\w+)\s*(\[\s*[^\]\s][^\]]*\])?[^=;]*=\s*([^;]+);", body[m.start(3) : end]
                ) if end > 0 else []
                coverpoints[f"{group.group(1)}.{m.group(1) or expr}"] = {
                    "expr": expr,
                    # b[4] shares the values between 4 bins, so b[1] does not mean the value 1
                    "bins": {name: "" if size else " ".join(value.split()) for name, size, value in bins},
                }
    return coverpoints


def _samples(target_bin: str, var: str, coverpoints: dict[str, dict]) -> bool:
    """Return True if the coverpoint of this bin measures the variable (by expression or by name)."""
    group, point = target_bin.split(".", 2)[:2]
    # The sampled expression is the best evidence, because a coverpoint label can be any text
    expr = coverpoints.get(f"{group}.{point}", {}).get("expr", "")
    var_tokens, point_tokens = _name_tokens(var), _name_tokens(point)
    names = [point_tokens, *(_name_tokens(word) for word in re.findall(r"\w+", expr))]
    # A one-word name such as `data` is part of many labels, so it must be the whole label
    return any(var_tokens == name or (len(var_tokens) > 1 and _contains_tokens(name, var_tokens)) for name in names)


def _bin_values(target_bin: str, coverpoints: dict[str, dict]) -> str:
    """Return the values that hit a bin as text: `5` for legal[5], or its definition in the covergroup."""
    parts = target_bin.split(".", 2)
    if len(parts) != 3:
        return ""
    bins = coverpoints.get(f"{parts[0]}.{parts[1]}", {}).get("bins", {})
    if m := re.search(r"(\w+)\[([^\[\]]+)\]$", parts[2]):  # array bin: the value is in the brackets
        is_value = bins.get(m.group(1)) or m.group(1) == "auto" or not re.fullmatch(r"[\d:]+", m.group(2))
        return m.group(2) if is_value else ""
    return bins.get(parts[2], "")


def _enum_numbers(state: AgentState) -> dict[str, Optional[int]]:
    return {lit: number for literals in state["enum_groups"].values() for lit, number in literals.items()}


def _overlap(first: Optional[list], second: Optional[list]) -> bool:
    return any(a <= d and c <= b for a, b in first or [] for c, d in second or [])


def _direct_variables(state: AgentState, target_bin: str) -> list[tuple[str, str]]:
    """Return the (class, variable) pairs whose own value is what the bin counts, or [] if this is not sure."""
    group, point = target_bin.split(".", 2)[:2] if target_bin.count(".") >= 2 else ("", "")
    sampled = state["coverpoints"].get(f"{group}.{point}", {}).get("expr") or point
    name = re.split(r"\.|::", sampled)[-1]
    if not re.fullmatch(r"[\w.:]+", sampled) or re.search(r"(?i)^o_|_o$", name):
        return []  # a calculation such as `len > 5`, a part such as `len[7:4]`, or an output of the design
    values = set(re.findall(r"\w+", _bin_values(target_bin, state["coverpoints"])))
    types = {name for name, literals in state["enum_groups"].items() if values & set(literals)}
    every = [(cls, var, kind) for cls, cls_vars in state["class_rand_vars"].items() for var, kind in cls_vars.items()]
    tokens = _name_tokens(name)
    # The names are equal, or the coverpoint only adds a prefix: rdi_lane_map measures lane_map
    same_name = [
        (cls, var)
        for cls, var, kind in every
        if (not types or kind in types)
        and ((own := _name_tokens(var)) == tokens or (len(own) > 1 and tokens[-len(own) :] == own))
    ]
    same_type = [(cls, var) for cls, var, kind in every if kind in types]
    return same_name or (same_type if len(same_type) == 1 else [])


def _find_hitting_items(state: AgentState, target_bin: str) -> dict[str, list[str]]:
    """Return {dist_id: items whose value hits the bin} for every dist that can be compared."""
    numbers = _enum_numbers(state)
    wanted = _to_ranges(_bin_values(target_bin, state["coverpoints"]), numbers)
    if not wanted:
        return {}
    direct = _direct_variables(state, target_bin)
    hitting: dict[str, list[str]] = {}
    for cls, dists in state["class_dists"].items():
        for d in dists:
            values = {it["item"]: _to_ranges(it["item"], numbers) for it in d["items"]}
            if (cls, d["variable"].split("[")[0]) in direct and None not in values.values():
                hitting[d["dist_id"]] = [item for item, ranges in values.items() if _overlap(ranges, wanted)]
    return hitting


def _split_top(text: str, operator: str) -> list[str]:
    """Split a binsof expression at an operator that is outside every bracket."""
    text = text.strip()
    if text.startswith("(") and _find_matching_brace(text.translate(str.maketrans("(){}", "{}  ")), 0) == len(text) - 1:
        text = text[1:-1]
    parts, depth = [""], 0
    for piece in re.split(rf"({re.escape(operator)}|[(){{}}])", text):
        depth += (piece in ("(", "{")) - (piece in (")", "}"))
        if piece == operator and depth == 0:
            parts.append("")
        else:
            parts[-1] += piece
    return parts


def _find_missing_parts(state: AgentState, target_bin: str) -> tuple[list[str], bool]:
    """Return the uncovered coverpoint bins without which a cross bin cannot be hit, and if every part was found."""
    group = target_bin.split(".", 1)[0]
    numbers = _enum_numbers(state)
    missing: list[str] = []
    all_found = True
    for clause in _split_top(_bin_values(target_bin, state["coverpoints"]), "&&"):
        parts: list[str] = []
        for choice in _split_top(clause, "||"):
            m = re.fullmatch(r"\s*binsof\s*\(\s*(\w+)(?:\.(\w+))?\s*\)\s*(?:intersect\s*\{(.*)\})?\s*", choice, flags=re.S)
            if m is None:
                parts = []  # not understood (e.g., a negation), so nothing is claimed about this clause
                break
            wanted = _to_ranges(m.group(3), numbers) if m.group(3) else None
            for name in state["bin_covered"]:
                name_group, point, bin_name = name.split(".", 2)
                if (name_group, point) != (group, m.group(1)) or m.group(2) not in (None, bin_name.split("[")[0]):
                    continue
                if not m.group(3) or _overlap(_to_ranges(_bin_values(name, state["coverpoints"]), numbers), wanted):
                    parts.append(name)
        if parts and not any(state["bin_covered"][name] for name in parts):
            missing += parts
        all_found = all_found and bool(parts)
    return missing, all_found


def _read_scripts(cov_file_path: str) -> str:
    """Return the text of the regression scripts (.do) next to the report, without comments."""
    scripts = sorted(Path(cov_file_path).parent.glob("*.do"))
    return re.sub(r"#.*", "", "\n".join(_read_text(script)[0] for script in scripts))


def _find_ran_tests(cov_file_path: str, tests: list[str]) -> list[str]:
    """Return the tests that made the report: from its file name, or from the regression script (.do) next to it."""
    path = Path(cov_file_path)
    if named := [test for test in tests if re.search(rf"(?i)(?<![a-z0-9]){test}(?![a-z0-9])", path.stem)]:
        return named
    words = set(re.findall(r"\w+", _read_scripts(cov_file_path)))
    return [test for test in tests if test in words]


def _find_tests(state: AgentState, steps: list[set[str]]) -> list[str]:
    """Return the tests that send one value of each step, in order. Directed tests come before long ones."""
    def sends(flow: list[list[str]]) -> bool:
        places = {(i, j) for i, group in enumerate(flow) for j, lit in enumerate(group) if lit in steps[0]}
        for step in steps[1:]:
            # The next value comes later in the same sequence, or in the sequence that starts right after it
            places = {
                (i, j)
                for i, group in enumerate(flow)
                for j, lit in enumerate(group)
                if lit in step and any((a == i and b < j) or a == i - 1 for a, b in places)
            }
        return bool(places)

    flows = state["sequences"]["flows"]
    return sorted((test for test in flows if any(map(sends, flows[test]))), key=lambda test: (len(flows[test]), test))


def _describe_enums(state: AgentState) -> str:
    """List every enum type with its literals and their values, for the prompts."""
    return "\n".join(f"- {name}: {literals}" for name, literals in state["enum_groups"].items()) or "(none)"


def _decide_by_test(state: AgentState, values: str, reason: str) -> dict:
    """Decide a bin that only the sequences control: name the tests that send its values."""
    steps = [{w for w in re.findall(r"\w+", part) if w in state["enum_values"]} for part in values.split("=>")]
    decision = {"mode": "test", "tests": [], "cause": f"needs {' '.join(values.split())}"}
    sent = set(state["sequences"]["sent"])
    after = state["sequences"]["after"]
    broken = [
        " or ".join(sorted(step))
        for step, following in zip(steps, steps[1:])
        if step and all(after.get(lit) and not after[lit] & following for lit in step)
    ]
    if re.search(r"\)\s*,\s*\(|\[\s*(\*|->|=)", values):
        note = "Its definition has several orders or a repetition, which the rules do not read. Check the sequences by hand."
    elif not all(steps):
        note = "It names no enum value, so the test is unknown. Try more seeds, or change a sequence."
    elif not state["sequences"]["flows"]:
        note = "Add the sequence and test files to this folder to see which test covers it."
    elif unsent := [" or ".join(sorted(step)) for step in steps if not step & sent]:
        note = f"No sequence names {', '.join(unsent)}, so a new sequence is needed, unless a loop builds the value."
    elif not (tests := _find_tests(state, steps)):
        note = "No test was found that sends this in this order. Check by hand, because a loop can hide it. If none does, add a scenario."
    elif broken:
        decision["mode"] = "review"
        note = (
            f"The sequences seem to send other values after every {', '.join(broken)}, so the next value of this order does "
            "not follow directly. Check by hand: change the bin or the sequence."
        )
    elif ran := [test for test in tests if test in state["ran_tests"]]:
        decision["mode"] = "review"
        note = f"{ran[0]} is in this report and its code already sends it, so running it again is not the answer."
        if len(steps) > 2:
            note += " A middle value that stays for several samples breaks a `=>` chain: sample when the value changes."
        else:
            note += " Check that the test reaches this point, and when the coverpoint is sampled."
    else:
        decision["tests"] = tests
        note = "Run one of `tests`."
        if len(steps) > 2:
            note += " If it stays empty, sample when the value changes: a repeated middle value breaks a `=>` chain."
    return {**decision, "reasoning": f"{reason} {note}"}


def _decide_by_rules(state: AgentState, target_bin: str) -> Optional[dict]:
    """Decide a bin by fixed rules, to check the answer of Gemini. None means: the rules cannot tell."""
    values = _bin_values(target_bin, state["coverpoints"])
    if "binsof" in values:
        missing, all_found = _find_missing_parts(state, target_bin)
        if missing:
            first = _decide_by_rules(state, missing[0]) or {}
            reason = f"This cross bin needs {', '.join(missing)}, which is not covered yet. Solve that bin first."
            return {
                "mode": "blocked", "reasoning": reason, "blocked_by": missing,
                "cause": first.get("cause", f"needs {missing[0]}"),
            }
        if not all_found:
            return None
        reason = (
            "Every part was seen, but not together. Run the same test with more "
            "seeds. If it stays empty, check the `iff` condition and when the cross is sampled."
        )
        return {"mode": "test", "tests": [], "reasoning": reason, "cause": "parts not seen together"}

    if "=>" in values:
        return _decide_by_test(state, values, "This bin needs an order of values, and a constraint controls one item.")

    direct = _direct_variables(state, target_bin)
    fixed = state["sequences"]["fixed"]
    if direct and all(var in fixed.get(cls, []) for cls, var in direct):
        names = ", ".join(sorted({var for _, var in direct}))
        return _decide_by_test(state, values, f"Every sequence sets {names} itself, so a constraint has no effect.")

    # The value is already in a hand-written dist: raise its weight
    hitting = _find_hitting_items(state, target_bin)
    usable: dict[str, list[dict]] = {}
    problems: list[str] = []
    for cls, dists in state["class_dists"].items():
        for d in dists:
            items = [it for it in d["items"] if it["item"] in hitting.get(d["dist_id"], [])]
            if not items or d["variable"].split("[")[0] in fixed.get(cls, []):
                continue
            unreached = [lit for lit in re.findall(r"\w+", d["condition"] or "") if lit in _unreached_literals(state, cls, d)]
            if unreached:
                problems.append(f"{d['dist_id']} is active only in {', '.join(unreached)}, which has no hit in this report.")
            elif raisable := [it for it in items if it["weight"]]:
                usable.setdefault(cls, []).extend(
                    {"dist_id": d["dist_id"], "item": it["item"], "old_weight": it["weight"],
                     "reason": f"This value hits {target_bin}."}
                    for it in raisable
                )
            else:
                problems.append(f"The weight in {d['dist_id']} is 0, so the team disabled this value on purpose.")
    if len(usable) > 1:
        return None  # two item classes have this variable
    if usable:
        cls, changes = next(iter(usable.items()))
        _balance_weights([{"target_class": cls, "weight_changes": changes}], state["class_dists"])
        if all(ch["new_weight"] == ch["old_weight"] for ch in changes):
            usable = {}
            problems = ["This value is common already, so its weight is not the reason. Check that the test reaches this dist."]
    if usable:
        items = " or ".join(dict.fromkeys(ch["item"] for ch in changes))
        return {
            "mode": "patch", "target_class": cls, "weight_changes": changes, "cause": f"needs {items}",
            "constraint_name": changes[0]["dist_id"].split("#")[0],
            "reasoning": f"{items} hits this bin and is already in a hand-written dist, so its weight is raised.",
        }
    if problems:
        return {"mode": "skip", "reasoning": " ".join(problems), "cause": " ".join(problems)}
    return None


def _unreached_literals(state: AgentState, cls: str, dist: dict) -> set[str]:
    """Return the literals of the dist condition whose own bin was never hit."""
    seen: dict[str, bool] = {}
    for name, covered in state["bin_covered"].items():
        literals = [w for w in re.findall(r"\w+", _bin_values(name, state["coverpoints"])) if w in state["enum_values"]]
        # The bin must measure the variable of the condition, not another one of the same type
        if len(literals) == 1 and any(
            c == cls and re.search(rf"\b{var}\b", dist["condition"]) for c, var in _direct_variables(state, name)
        ):
            seen[literals[0]] = seen.get(literals[0], False) or covered
    return {lit for lit, covered in seen.items() if not covered}


def _describe_facts(state: AgentState, target_bin: str) -> str:
    """List what the report and the testbench say about a bin, without saying what to do."""
    lines: list[str] = []
    group, point = target_bin.split(".", 2)[:2] if target_bin.count(".") >= 2 else ("", "")
    values = _bin_values(target_bin, state["coverpoints"])
    sampled = state["coverpoints"].get(f"{group}.{point}", {}).get("expr", "")
    if sampled:
        lines.append(f"The coverpoint samples: {sampled}")
    if values:
        lines.append(f"The bin is hit by: {values}")

    # A cross: which bins of its coverpoints were hit
    for part in dict.fromkeys(re.findall(r"\w+", sampled)):
        names = [name for name in state["bin_covered"] if name.startswith(f"{group}.{part}.")]
        if part != point and names:
            hit = [name.split(".", 2)[2] for name in names if state["bin_covered"][name]]
            not_hit = [f"{name} = {_bin_values(name, state['coverpoints'])}" for name in names if not state["bin_covered"][name]]
            lines.append(f"Coverpoint {part} | hit: {hit} | NOT hit: {not_hit or 'none'}")

    # The order of values: each sequence once, then the sequences of each test
    wanted = set(re.findall(r"\w+", values)) & set(state["enum_values"])
    flows = state["sequences"]["flows"]
    if wanted and flows:
        numbers: dict[tuple, str] = {}
        tests: dict[str, list[str]] = {}
        for test, scenarios in flows.items():
            for flow in scenarios:
                order = " > ".join(numbers.setdefault(tuple(step), f"S{len(numbers) + 1}") for step in flow)
                tests.setdefault(order, []).append(test + (" (in this report)" if test in state["ran_tests"] else ""))
        lines.append("Values named by each sequence, in the order of the code (a loop or an `if` can send others in between):")
        lines += [f"  {number}: {', '.join(step)}" for step, number in numbers.items() if wanted & set(step)]
        lines.append("Sequences of each test, in order (a sequence that is not listed above names no value of this bin):")
        lines += [f"  {', '.join(dict.fromkeys(names))}: {order}" for order, names in tests.items()]
        lines += [
            f"  After {lit}, the sequences send: {sorted(values_after)}"
            for lit, values_after in state["sequences"]["after"].items()
            if lit in wanted and values_after
        ]
    return "\n".join(lines)


def _check_against_rules(state: AgentState, rule: Optional[dict], answer: dict) -> list[str]:
    """Compare the answer of Gemini with the fixed rules and the files. An empty list means: accepted."""
    mode, target_bin = answer["mode"], state["target_bin"]
    if mode == "test" and state["sequences"]["flows"]:
        if unknown := sorted(set(answer["tests"]) - set(state["sequences"]["flows"])):
            return [f"These tests do not exist: {unknown}. Available: {sorted(state['sequences']['flows'])}."]
        if ran := sorted(set(answer["tests"]) & set(state["ran_tests"])):
            return [f"{ran} ran already in this report, and the bin is still not hit."]
    if mode == "blocked":
        open_bins = {name for name, covered in state["bin_covered"].items() if not covered} | set(state["uncovered_bins"])
        if not answer["blocked_by"] or not set(answer["blocked_by"]) <= open_bins - {target_bin}:
            return ["`blocked_by` must list full names of uncovered bins, e.g., 'my_cvg.my_point.my_bin'."]
    if rule is None:
        return []

    accepted = {rule["mode"]}
    if rule["mode"] == "skip" or (rule["mode"] == "test" and not rule["tests"]):
        accepted |= {"test", "review"}  # the rule names no test either, so both answers mean: check the stimulus
    if mode not in accepted:
        return [f"Mode '{mode}' does not fit this bin. {rule['reasoning']}"]
    if mode == "patch":
        right = {(ch["dist_id"], ch["item"]) for ch in rule["weight_changes"]}
        if wrong := {(ch["dist_id"], " ".join(ch["item"].split())) for ch in answer["weight_changes"]} - right:
            return [f"These items do not help this bin: {sorted(wrong)}. {rule['reasoning']}"]
    if mode == "blocked" and not set(answer["blocked_by"]) <= set(rule["blocked_by"]):
        return [f"`blocked_by` names the wrong bins. {rule['reasoning']}"]
    if mode == "test" and rule.get("tests") and not set(answer["tests"]) <= set(rule["tests"]):
        return [f"Not all of these tests send the needed values in order: {answer['tests']}. {rule['reasoning']}"]
    return []


def _find_same_cause(state: AgentState, rule: Optional[dict]) -> Optional[dict]:
    """Return a finished result with the same cause, so Gemini is asked once per cause and not once per bin."""
    if rule is None:
        return None
    return next(
        (
            res for res in state["completed_results"]
            if (res.get("rule_mode"), res.get("cause")) == (rule["mode"], rule["cause"]) and not res.get("same_cause_as")
        ),
        None,
    )


def _match_bins_to_dists(
    bins: list[str],
    class_dists: dict[str, list[dict]],
    class_constraints: dict[str, list[str]],
    class_rand_vars: dict[str, list[str]],
    coverpoints: dict[str, dict],
) -> dict[str, list[str]]:
    """Map each coverpoint bin to the existing dists that can probably hit it (by name only)."""
    # A dist also controls the variables its own variable implies: (flit_pat == X) -> i_lp_data == ...
    dist_info: list[tuple[dict, list[str]]] = []
    for cls, dists in class_dists.items():
        for d in dists:
            var = d["variable"].split("[")[0]
            controlled = {var}
            for code in class_constraints.get(cls, []):
                for rhs in re.findall(rf"\b{re.escape(var)}\b[^;{{}}]*->\s*([^;]*);", code):
                    controlled |= {v for v in class_rand_vars[cls] if re.search(rf"\b{re.escape(v)}\b", rhs)}
            dist_info.append((d, sorted(controlled)))
    # Dists without a condition are always active, so they are the easiest to use
    dist_info.sort(key=lambda entry: bool(entry[0]["condition"]))

    hints: dict[str, list[str]] = {}
    for name in bins:
        parts = name.split(".", 2)
        if len(parts) != 3:
            continue  # a simple report has no coverpoint names
        bin_tokens = _name_tokens(parts[2])
        def names_item(item: str) -> bool:
            tokens = _name_tokens(item)
            if len(bin_tokens) == 1:
                return bin_tokens == tokens and not bin_tokens[0].isdigit()
            return set(bin_tokens) <= set(tokens)

        matched = [
            d["dist_id"]
            for d, controlled in dist_info
            if any(_samples(name, v, coverpoints) for v in controlled) or any(names_item(it["item"]) for it in d["items"])
        ]
        if matched:
            hints[name] = matched
    return hints


def _find_no_data_warnings(cov_text: str) -> list[str]:
    """Warn when a data `valid` input never went high, because data weights then change nothing."""
    hits_by_bin, is_cross = _read_covergroup_hits(cov_text)
    data_groups: set[str] = set()                  # covergroups that also have a data coverpoint
    high_hits: dict[tuple[str, str], int] = {}     # (covergroup, valid signal) -> hits of its "high" bin
    for name, (hits, _) in hits_by_bin.items():
        group, point, bin_name = name.split(".", 2)
        tokens = _name_tokens(point)
        if is_cross[name] or not tokens:
            continue
        if any(tok.endswith("data") for tok in tokens):  # data, wdata
            data_groups.add(group)
        is_output = re.search(r"(?i)^o_|_o$", point) is not None
        is_valid_input = re.search(r"(?<!in)valid$|vld$", tokens[-1]) and not is_output  # valid, wvalid
        if is_valid_input and re.fullmatch(r"(?i)high|hi|one|1|set|true|asserted|active|auto\[1\]", bin_name):
            high_hits[(group, point)] = high_hits.get((group, point), 0) + hits
    return [
        f"{point} never went high in this report: the test sent no data. "
        "Weight changes on data bins will not show in coverage. Use a report from a test that sends data."
        for (group, point), hits in high_hits.items()
        if hits == 0 and group in data_groups
    ]


def _describe_chunk(doc) -> str:
    """Build a header from the metadata that rag_setup.py saved with the chunk."""
    meta = doc.metadata
    fields = [f"Source: {meta.get('source', 'unknown file')}", f"Page: {meta.get('page', 'N/A')}"]
    if meta.get("section"):
        fields.append(f"Section: {meta['section']}")
    if meta.get("block"):
        fields.append(f"Block: {meta['block']}")
    fields.append(f"RTL status: {meta.get('status', 'not stated')}")  # missing in older databases
    if meta.get("rtl_gap") or re.search(r"\bRTL (?:Gap|Reality)\b", doc.page_content, flags=re.I):
        fields.append("contains RTL gap notes")
    return f"[{' | '.join(fields)}]"


def _is_about_bin(quote: str, names: list[str]) -> bool:
    """Return True if a quote mentions the bin: two neighbouring words of a name, or a name in capitals."""
    quote_tokens = re.findall(r"[a-z0-9]+", quote.lower())
    capitals = {word.lower() for word in re.findall(r"[A-Z0-9]{4,}", quote)}  # e.g., SBINIT, LINKINIT
    for name in names:
        tokens = _name_tokens(name)
        if any(_contains_tokens(quote_tokens, tokens[i : i + 2]) for i in range(len(tokens) - 1)):
            return True
        if capitals & {tok for tok in tokens if not tok.isdigit()}:
            return True
    return False


def _verify_spec_quotes(quotes: list[str], chunks: list[dict], names: list[str]) -> list[dict]:
    """Keep only quotes that exist in a retrieved chunk and mention the bin; the page comes from the chunk."""
    verified: list[dict] = []
    for quote in quotes:
        words = re.findall(r"[a-z0-9]+", quote.lower())
        if len(words) < MIN_QUOTE_WORDS or not _is_about_bin(quote, names):
            continue
        for chunk in chunks:
            if _contains_tokens(re.findall(r"[a-z0-9]+", chunk["text"].lower()), words):
                verified.append({"file": chunk["file"], "page": chunk["page"], "quote": " ".join(quote.split())})
                break
    return verified


def _exact_phrase(target_bin: str, enum_groups: dict[str, dict]) -> Optional[re.Pattern]:
    """Return a pattern for the full bin name, or None if the name is too general to search for."""
    name = target_bin.split(".", 2)[-1]
    if m := re.search(r"\[(\w+)\]$", name):  # array bin: the value is in the brackets
        name = m.group(1)
    tokens = _name_tokens(name)
    # A first word that all literals of the enum share is a coding style, not a part of the name
    for literals in enum_groups.values():
        if name in literals and len(literals) > 1 and len({lit.split("_")[0] for lit in literals}) == 1:
            tokens = tokens[1:]
            break
    # Names such as `ones`, `all_A`, or `same_cycle` match unrelated text, so they are not searched
    if sum(len(tok) >= 5 for tok in tokens) < 2:
        return None
    return re.compile(r"\b" + r"[\W_]+".join(map(re.escape, tokens)) + r"\b", flags=re.I)


def _find_exact_chunks(state: AgentState, all_chunks: list[tuple[str, dict]]) -> list[dict]:
    """Find the chunks that contain the full bin name; the closest to the matching dist come first."""
    phrase = _exact_phrase(state["target_bin"], state["enum_groups"])
    if phrase is None:
        return []
    hint_ids = state["bin_dist_hints"].get(state["target_bin"], [])
    related = {
        word
        for dists in state["class_dists"].values()
        for d in dists
        if d["dist_id"] in hint_ids[:1]
        for word in _name_tokens(re.sub(r"\W+", "_", d["condition"] or ""))
        if len(word) >= 4
    }

    found: list[tuple[int, dict]] = []
    for text, meta in all_chunks:
        body = re.sub(r"^\[Section:[^\n]*\n", "", text)
        match = phrase.search(body)
        # An unimplemented feature is a warning about the RTL, not a rule to cite
        if match is None or meta.get("status") == "unimplemented":
            continue
        # The sentence around the name: from the previous full stop or bullet to the next one
        starts = [m.end() for m in re.finditer(r"[.!?:]\s+|\u2022\s*", body[: match.start()])]
        end = re.search(r"[.!?](?=\s|$)|\n\s*\u2022", body[match.end() :])
        begin = max(starts[-1] if starts else 0, match.start() - 200)
        stop = match.end() + min(end.start() if end else 200, 200)
        quote = " ".join(body[begin:stop].split())
        score = len(related & set(re.findall(r"[a-z0-9]+", quote.lower())))
        # Cite the sentence only if it is also about the state that the dist belongs to
        found.append((score, {"text": text, "meta": meta, "quote": quote if score else ""}))

    found.sort(key=lambda entry: -entry[0])
    chosen: dict[tuple, dict] = {}
    for _, chunk in found:
        chosen.setdefault((chunk["meta"].get("source"), chunk["meta"].get("page")), chunk)
    return list(chosen.values())[:MAX_EXACT_CHUNKS]


def _build_source(state: AgentState, data: dict, mode: str, target_class: str) -> dict:
    """Say where a result really comes from: the testbench file, and spec pages only when verified."""
    changes = (data.get("weight_changes") or []) if mode == "patch" else []
    changed_ids = {ch["dist_id"] for ch in changes}
    names = [*state["target_bin"].split(".", 2)[-2:], *(ch["item"] for ch in changes)]
    spec_pages = _verify_spec_quotes(data.get("spec_quotes") or [], state["rag_chunks"], names)
    # Pages that Python found by the exact bin name do not depend on what the model quoted
    for chunk in state["rag_chunks"]:
        if chunk["exact_quote"] and all((p["file"], p["page"]) != (chunk["file"], chunk["page"]) for p in spec_pages):
            spec_pages.append({"file": chunk["file"], "page": chunk["page"], "quote": chunk["exact_quote"]})

    testbench = "none"
    if target_class in state["class_files"] and mode in {"patch", "new"}:
        testbench = state["class_files"][target_class]
        constraints = [dist_id.split("#")[0] for dist_id in sorted(changed_ids)]
        # Also name the constraints that the patched variable controls: (flit_pat == X) -> i_lp_data == ...
        variables = {
            d["variable"].split("[")[0]
            for d in state["class_dists"].get(target_class, [])
            if d["dist_id"] in changed_ids
        }
        all_code = [
            *state["class_hard_constraints"].get(target_class, []),
            *state["class_soft_constraints"].get(target_class, []),
        ]
        for code in all_code:
            if any(re.search(rf"\b{re.escape(var)}\b[^;{{}}]*->", code) for var in variables):
                constraints.append(re.match(r"constraint\s+(\w+)", code).group(1))
        if constraints:
            testbench += f" ({', '.join(dict.fromkeys(constraints))})"
    return {"testbench": testbench, "spec_pages": spec_pages}


def _remove_unverified_pages(text: str, spec_pages: list[dict]) -> str:
    """Replace page numbers in free text unless the same page was verified."""
    verified = {str(p["page"]) for p in spec_pages}

    def check(m: re.Match) -> str:
        return m.group(0) if set(re.findall(r"\d+", m.group(0))) <= verified else "[unverified page removed]"

    return re.sub(r"(?i)\b(?:pages?|pp?\.)\s*\d+(?:\s*(?:,|-|\u2013|and|&)\s*\d+)*", check, text)


def _soften_dists(sv_code: str) -> str:
    """Add `soft` to every generated dist, so a test can override it with randomize() with."""
    def add_soft(m: re.Match) -> str:
        if re.search(r"\bsoft\s*$", sv_code[: m.start()]):
            return m.group(0)
        return f"soft {m.group(0)}"

    return re.sub(r"\b[a-zA-Z_]\w*(?:\s*\[[^\]]*\])*\s+dist\s*\{", add_soft, sv_code)


def _value_count(entry: dict) -> int:
    """Return how many values share a dist entry: `[0:9] := 5` gives 5 to each of its 10 values."""
    m = re.fullmatch(r"\[\s*(\d+)\s*:\s*(\d+)\s*\]", entry["item"])
    return abs(int(m.group(2)) - int(m.group(1))) + 1 if m and entry["op"] == ":=" else 1


def _balance_weights(patch_results: list[dict], class_dists: dict[str, list[dict]]) -> None:
    """Compute the new weights of each dist together, always from the original weights.

    Every requested item is multiplied by WEIGHT_STEP, so no other value loses more than half of its share.
    """
    changes_by_dist: dict[tuple[str, str], list[dict]] = {}
    for res in patch_results:
        for ch in res["weight_changes"]:
            ch["new_weight"] = ch["old_weight"]
            changes_by_dist.setdefault((res["target_class"], ch["dist_id"]), []).append(ch)

    for (cls, dist_id), changes in changes_by_dist.items():
        dist = next((d for d in class_dists.get(cls, []) if d["dist_id"] == dist_id), None)
        if dist is None:
            continue  # the validator reports an unknown dist
        entries = {it["item"]: it for it in dist["items"] if it["weight"]}  # a weight of 0 stays disabled
        total = {name: it["weight"] * _value_count(it) for name, it in entries.items()}
        old_sum = sum(total.values())
        requested = {" ".join(ch["item"].split()) for ch in changes} & set(entries)
        raised = {name for name in requested if total[name] < COMMON_SHARE * old_sum}
        if raised == set(entries):
            raised = set()  # raising every value changes no probability

        new_sum = old_sum + (WEIGHT_STEP - 1) * sum(total[name] for name in raised)
        for ch in changes:
            name = " ".join(ch["item"].split())
            if name not in entries:
                continue
            factor = WEIGHT_STEP if name in raised else 1
            ch["new_weight"] = entries[name]["weight"] * factor
            ch["share"] = f"{100 * total[name] / old_sum:.1f}% -> {100 * total[name] * factor / new_sum:.1f}%"


def _validate_weight_changes(state: AgentState, cls: str, changes: list[dict]) -> list[str]:
    """Check every proposed weight edit against the parsed dist blocks of the class."""
    if not changes:
        return ["Mode 'patch' needs at least one entry in weight_changes."]

    errors: list[str] = []
    dist_map = {d["dist_id"]: d for d in state["class_dists"].get(cls, [])}
    hitting = _find_hitting_items(state, state["target_bin"])
    for ch in changes:
        dist = dist_map.get(ch["dist_id"])
        if dist is None:
            errors.append(f"Unknown dist_id '{ch['dist_id']}'. Available: {list(dist_map)}.")
            continue
        weights = {it["item"]: it["weight"] for it in dist["items"]}
        item = " ".join(ch["item"].split())
        if item not in weights:
            errors.append(
                f"Item '{item}' is not in {ch['dist_id']}. Available: {list(weights)}. "
                "Use mode 'new' if the needed value is not listed."
            )
        elif dist["variable"].split("[")[0] in state["sequences"]["fixed"].get(cls, []):
            errors.append(f"Every sequence sets '{dist['variable']}' with ==, so its weights have no effect.")
        elif item not in hitting.get(ch["dist_id"], [item]):
            errors.append(
                f"'{item}' does not hit this bin. Items of {ch['dist_id']} that hit it: {hitting[ch['dist_id']] or 'none'}."
            )
        elif weights[item] is None:
            errors.append(f"Weight of '{item}' in {ch['dist_id']} is not a plain number.")
        elif weights[item] == 0:
            errors.append(
                f"Weight of '{item}' in {ch['dist_id']} is 0, so the team disabled this value on purpose. "
                "Use mode 'skip' and explain this in reasoning."
            )
        elif ch["old_weight"] != weights[item]:
            errors.append(f"old_weight of '{item}' is {weights[item]}, not {ch['old_weight']}.")
        elif ch["new_weight"] <= weights[item]:
            errors.append(
                f"'{item}' already is a common value of {ch['dist_id']}, so its weight is not why the bin is missed. "
                "Use mode 'skip' and explain this in reasoning."
            )
    return errors


def _check_new_code(state: AgentState, cls: str, sv_code: str) -> list[str]:
    """Check the syntax, names, and usefulness of a new constraint block of one class."""
    cls_vars = state["class_rand_vars"][cls]
    errors: list[str] = []
    if not sv_code.startswith("constraint "):
        errors.append("Code must start with the 'constraint <name>' keyword.")
    if sv_code.count("{") != sv_code.count("}") or "{" not in sv_code:
        errors.append("Unbalanced or missing curly braces '{ }'.")
    if ";" not in sv_code:
        errors.append("Missing semicolon ';' inside constraint body.")
    if re.search(r"\binside\s*\{[^}]*;[^}]*\}", sv_code):
        errors.append("Illegal semicolon ';' inside `inside { ... }` set.")
    if re.search(r"(?<!')\b[01_]+[bB]\b", sv_code):
        errors.append("Invalid SystemVerilog binary literal (e.g., '011b'). Use sized format like 3'b011.")
    for low, high in re.findall(r"\binside\s*\{[^}]*\[(\d+)\s*:\s*(\d+)\]", sv_code):
        if int(low) > int(high):
            errors.append(f"Reversed range [{low}:{high}] inside `inside {{}}`; use [{high}:{low}].")

    used = [var for var in cls_vars if re.search(rf"\b{re.escape(var)}\b", sv_code)]
    fixed = state["sequences"]["fixed"].get(cls, [])
    if not used:
        errors.append(f"Constraint must reference at least one rand variable from `{cls}`: {list(cls_vars)}.")
    elif set(used) <= set(fixed):
        errors.append(f"Every sequence sets {used} with ==, so this constraint has no effect. Use mode 'skip'.")
    body = sv_code[sv_code.find("{") + 1 :]
    if any(re.search(r"==|\binside\b|\bdist\b|[<>]", part) and "soft" not in part for part in body.split(";")):
        errors.append("Every statement must be `soft`. A hard one would force its value on every item of every test.")
    for d in state["class_dists"].get(cls, []):
        var = d["variable"].split("[")[0]
        same = [it["item"] for it in d["items"] if re.search(rf"\b{var}\b[^;]*(?<!\w){re.escape(it['item'])}(?!\w)", body)]
        if same:
            errors.append(f"{d['dist_id']} already gives `{var}` the value(s) {same}. Use mode 'patch', not a second rule.")
    allowed = set(cls_vars) | set(state["enum_values"]) | set(state["class_known_symbols"].get(cls, []))
    if undeclared := _find_undeclared_identifiers(sv_code, allowed):
        errors.append(
            f"Undeclared or cross-class variable(s) found for `{cls}`: {undeclared}. "
            f"ONLY use `{cls}` rand vars {list(cls_vars)} or declared enums."
        )
    return errors


def _apply_weight_patches(state: AgentState, patch_results: list[dict]) -> None:
    """Write patched copies of the seq_item files. The files in inputs/ are never changed."""
    block_output_dir = OUTPUT_DIR / state["block_name"]
    # _balance_weights gives the same item the same weight in every bin, so the last entry is as good as any
    wanted = {
        (res["target_class"], ch["dist_id"], " ".join(ch["item"].split())): {**ch, "target_bin": res["target_bin"]}
        for res in patch_results
        for ch in res["weight_changes"]
    }
    applied: dict[str, list[dict]] = {}
    edits_by_file: dict[str, list[tuple[tuple[int, int], int]]] = {}
    classes = _find_classes(state["sv_file_paths"])
    for cls, info in classes.items():
        for constraint in _extract_constraints(info["text"], info["start"], info["end"]):
            for d in constraint["dists"]:
                for it in d["items"]:
                    if ch := wanted.get((cls, d["dist_id"], it["item"])):
                        applied.setdefault(cls, []).append(ch)
                        edits_by_file.setdefault(info["path"], []).append((it["span"], ch["new_weight"]))

    files = {info["path"]: info for info in classes.values()}
    for sv_path, edits in edits_by_file.items():
        source, encoding = files[sv_path]["source"], files[sv_path]["encoding"]
        # Replace from the end of the file backwards, so earlier positions stay valid
        for (start, end), new_weight in sorted(edits, reverse=True):
            source = source[:start] + str(new_weight) + source[end:]
        out_path = block_output_dir / "patched" / Path(sv_path).name
        out_path.parent.mkdir(parents=True, exist_ok=True)
        errors = "replace" if encoding == "utf-16" else "surrogateescape"
        out_path.write_bytes(source.encode(encoding, errors=errors))  # same encoding and line endings
        logger.info("Patched %d weight(s) in '%s' -> %s", len(edits), Path(sv_path).name, out_path)

    json_path = block_output_dir / "ai_report.json"
    if applied and json_path.exists():
        _update_report(json_path, "weight_patches", applied)


def _save_block_outputs(state: AgentState, results: list[dict]) -> None:
    """Persist per-class SystemVerilog constraint files and summary JSON report."""
    block_output_dir = OUTPUT_DIR / state["block_name"]
    block_output_dir.mkdir(parents=True, exist_ok=True)

    json_path = block_output_dir / "ai_report.json"

    # A new bin changes the balance of its dist, so all weights are computed again
    patch_results = [r for r in results if r.get("mode") == "patch"]
    _balance_weights(patch_results, state["class_dists"])
    for res in patch_results:
        raised = any(ch["new_weight"] > ch["old_weight"] for ch in res["weight_changes"])
        res["status"] = "CHECKED" if raised else "SKIPPED"
        res.pop("note", None)
        if not raised:
            res["note"] = (
                "Weight kept: this value is common already, or every value of the dist is uncovered. "
                "The weight is not the reason, so check that the test reaches this dist."
            )

    counts = {status: sum(r["status"] == status for r in results) for status in RESULT_STATUSES}

    # Only mode 'new' results carry code; 'patch' results are applied by the resolver node
    code_results = [r for r in results if r["status"] == "CHECKED" and r["mode"] == "new"]
    classes = sorted({r.get("target_class", "general") for r in code_results})
    for cls in classes:
        cls_results = [r for r in code_results if r.get("target_class", "general") == cls]
        # Working file only: these blocks may conflict until the resolver merges them
        cls_svh_path = block_output_dir / f"ai_constraints_{cls}.per_bin.svh"
        sections = [
            "// Auto-generated by UCIe 3.0 Verification Agent\n"
            f"// Block: {state['block_name'].upper()} | Class: {cls} | "
            f"Checked: {len(cls_results)} bin(s)\n"
        ]
        for res in cls_results:
            sections.append(
                f"// Target Bin: {res['target_bin']} (Constraint: {res['constraint_name']})\n"
                f"{res['sv_code']}\n"
            )
        _write_text(cls_svh_path, "\n".join(sections))

    causes: dict[str, list[str]] = {}
    for res in results:
        if res.get("cause"):
            causes.setdefault(res["cause"], []).append(res["target_bin"])

    # Who decided: `decisions` counts each cause once, `bins` counts every bin
    decided_by = {
        who: {
            "decisions": sum(r["decided_by"] == who and not r.get("same_cause_as") for r in results),
            "bins": sum(r["decided_by"] == who for r in results),
        }
        for who in ("gemini", "gemini_corrected", "rule", "none")
    }

    report_payload = {
        "block": state["block_name"],
        "input_fingerprint": state["input_fingerprint"],
        "total_uncovered_bins": len(state["uncovered_bins"]) + state["not_decided_count"],
        "not_decided_bins": state["not_decided_count"],
        **{f"{status.lower()}_bins": count for status, count in counts.items()},
        "decided_by": decided_by,
        "warnings": state["report_warnings"],
        "causes": causes,  # many bins often wait for one missing value
        "results": results,
        "rtl_conditions": state["rtl_conditions"],
    }
    _write_text(json_path, json.dumps(report_payload, indent=2))

    logger.info(
        "Checkpoint saved for '%s' (%d of %d bins done).",
        state["block_name"].upper(),
        len(results),
        len(state["uncovered_bins"]),
    )


def _write_unresolved_placeholder(cls_svh_path: Path, cls: str, reason: str) -> None:
    """Keep the `include'd file compilable and conflict-free when merging fails."""
    one_line_reason = " ".join(reason.split())[:300]
    _write_text(
        cls_svh_path,
        f"// UNRESOLVED: constraints for {cls} were not merged.\n"
        f"// Reason: {one_line_reason}\n"
        f"// Review ai_constraints_{cls}.per_bin.svh, then run the agent again.\n",
    )


def rewrite_query(raw_query: str) -> str:
    """Fix typos and expand UCIe 3.0 / UVM bin abbreviations for better RAG retrieval."""
    prompt = (
        "You are a hardware verification search assistant. "
        "Infer the protocol or design (e.g., UCIe 3.0, Synchronous FIFO, AXI) from the signals and bin name, "
        "and rewrite the query to maximize retrieval from the loaded specification PDFs. "
        "Return ONLY the rewritten search query.\n"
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
# 4. Node 1: Parser (Per-Class Regex Extraction + Smart Checkpoint Resume)
# ---------------------------------------------------------------------------
def parser_node(state: AgentState) -> dict:
    """Parse per-class rand variables, typed enum groups, hard constraints, and uncovered bins."""
    logger.info("--- [Node 1] Running Parser (Block: %s) ---", state["block_name"].upper())

    class_rand_vars: dict[str, dict[str, str]] = {}
    class_hard_constraints: dict[str, list[str]] = {}
    class_soft_constraints: dict[str, list[str]] = {}
    class_dists: dict[str, list[dict]] = {}
    class_known_symbols: dict[str, list[str]] = {}
    class_files: dict[str, str] = {}
    # 1. Read every enum with its numbers (including *_pkg.sv)
    enum_groups: dict[str, dict[str, Optional[int]]] = {}
    for sv_path in state["sv_file_paths"]:
        enum_groups.update(_parse_enums(_strip_sv_comments(_read_text(Path(sv_path))[0])))
    enum_values = list(dict.fromkeys(lit for literals in enum_groups.values() for lit in literals))

    # 2. Read every class that has rand variables (monitor/output-only classes are skipped)
    builtin_types = {"bit", "logic", "reg", "int", "integer", "byte", "shortint", "longint", "time", "enum", "struct"}
    classes = _find_classes(state["sv_file_paths"])
    for cls_name, info in classes.items():
        if _is_sequence(cls_name, classes):
            continue  # read below: a sequence shows how the items are used
        cls_vars = _parse_rand_vars(info["text"], info["start"], info["end"])
        if not cls_vars:
            logger.info("Class '%s' has no rand variables; not used.", cls_name)
            continue
        class_rand_vars[cls_name] = cls_vars
        class_files[cls_name] = Path(info["path"]).name

        unknown_types = sorted(set(cls_vars.values()) - builtin_types - set(enum_groups))
        if unknown_types:
            logger.warning(
                "Class '%s' uses type(s) %s that no file in this folder defines. "
                "Add the package file, otherwise the model does not know their values.",
                cls_name, unknown_types,
            )

        # 3. Extract every constraint in full: hard, soft, and dist weights
        constraints = _extract_constraints(info["text"], info["start"], info["end"])
        hard_c = [c["code"] for c in constraints if not c["has_soft"]]
        soft_c = [c["code"] for c in constraints if c["has_soft"]]
        dists = [d for c in constraints for d in c["dists"]]
        if hard_c:
            class_hard_constraints[cls_name] = hard_c
        if soft_c:
            class_soft_constraints[cls_name] = soft_c
        if dists:
            class_dists[cls_name] = dists

        # Names already used in the hand-written constraints are valid, even if their package is missing
        used = {name for c in constraints for name in _find_undeclared_identifiers(c["code"], set(cls_vars))}
        class_known_symbols[cls_name] = sorted(used - set(enum_values))
        logger.info(
            "Class '%s': %d hard, %d soft constraint(s), %d dist block(s).",
            cls_name, len(hard_c), len(soft_c), len(dists),
        )
    rand_vars = list(dict.fromkeys(v for vs in class_rand_vars.values() for v in vs))

    if not class_rand_vars:
        raise SkipBlock("none of its .sv/.svh files has a class with `rand` variables.")

    sequences = _read_sequences(classes, class_rand_vars, enum_values)
    logger.info("Read %d test(s). Variables that every sequence sets: %s", len(sequences["flows"]), sequences["fixed"])
    if not sequences["flows"]:
        logger.warning("No test files in this folder, so the agent cannot say which test covers a bin.")

    cov_text = _read_text(Path(state["cov_file_path"]))[0].replace("\r\n", "\n")
    uncovered_bins = _extract_uncovered_bins(cov_text)
    hits_by_bin, is_cross = _read_covergroup_hits(cov_text)
    bin_covered = {name: hits >= goal for name, (hits, goal) in hits_by_bin.items() if not is_cross[name]}
    rtl_conditions = _extract_rtl_conditions(cov_text)
    auto_cross, illegal_hits = _find_unlisted_bins(cov_text)
    if rtl_conditions:
        logger.info("%d RTL condition term(s) were never hit; they are listed in `rtl_conditions`.", len(rtl_conditions))

    # Bins that an existing dist can probably hit go first; the original order is kept otherwise
    all_constraints = {
        cls: class_hard_constraints.get(cls, []) + class_soft_constraints.get(cls, [])
        for cls in class_rand_vars
    }
    coverpoints = _parse_coverpoints(state["sv_file_paths"])
    if not coverpoints:
        logger.warning("No covergroup in this folder. Add the coverage collector, so each bin has a known meaning.")
    bin_dist_hints = _match_bins_to_dists(uncovered_bins, class_dists, all_constraints, class_rand_vars, coverpoints)
    always_active = {d["dist_id"] for ds in class_dists.values() for d in ds if not d["condition"]}

    def bin_priority(name: str) -> int:
        if name not in bin_dist_hints:
            return 2
        return 0 if always_active & set(bin_dist_hints[name]) else 1

    uncovered_bins.sort(key=bin_priority)
    logger.info(
        "Found %d uncovered bin(s); %d match an existing dist and run first.",
        len(uncovered_bins),
        len(bin_dist_hints),
    )

    all_bins = uncovered_bins
    if MAX_BINS is not None:
        uncovered_bins = uncovered_bins[:MAX_BINS]

    if not uncovered_bins:
        report_name = Path(state["cov_file_path"]).name
        if re.search(r"^\s*bin\s+\S+\s*:?\s*\d+", cov_text, flags=re.M) or "Row " in cov_text:
            raise SkipBlock(
                f"'{report_name}' has no uncovered functional bins. RTL condition terms not hit: {len(rtl_conditions)}. "
                f"Automatic cross bins not hit: {auto_cross}."
            )
        raise SkipBlock(f"no coverage bins were recognized in '{report_name}'. Is it a detailed QuestaSim text report?")

    # Only a warning: the weights are still patched
    report_warnings = _find_no_data_warnings(cov_text)
    if auto_cross:
        report_warnings.append(f"{auto_cross} automatic cross bins (<a,b>) are uncovered. The agent does not decide them.")
    if illegal_hits:
        report_warnings.append(f"Illegal bins were hit, so check the design or these bins: {', '.join(illegal_hits)}.")
    scripts = _read_scripts(state["cov_file_path"])
    if scripts and "sv_seed" not in scripts:
        report_warnings.append(
            "The .do script sets no -sv_seed, so every run repeats the same random values. "
            "Try other seeds first: a rare value may appear without a higher weight."
        )
    ran_tests = _find_ran_tests(state["cov_file_path"], list(sequences["flows"]))
    if ran_tests:
        logger.info("Tests that made this report: %s", ran_tests)
    elif sequences["flows"]:
        report_warnings.append(
            "The tests that made this report are unknown, so a suggested test may have run already. "
            "Put the test name in the report file name, or add the regression .do file to this folder."
        )
    for warning in report_warnings:
        logger.warning(warning)

    # Smart Checkpoint / Resume via SHA-256 input fingerprint
    fingerprint = _compute_input_fingerprint(state["cov_file_path"], state["sv_file_paths"])
    report_path = OUTPUT_DIR / state["block_name"] / "ai_report.json"

    completed_results = _load_checkpoint(report_path, fingerprint)
    if completed_results:
        done_bins = {r["target_bin"] for r in completed_results}
        remaining_bins = [b for b in uncovered_bins if b not in done_bins]
        uncovered_bins = [r["target_bin"] for r in completed_results] + remaining_bins
        logger.info(
            "Resuming from checkpoint: %d bin(s) already done, %d remaining.",
            len(completed_results),
            len(remaining_bins),
        )
    start_index = len(completed_results)
    target_bin = uncovered_bins[start_index] if start_index < len(uncovered_bins) else ""

    not_decided = [b for b in all_bins if b not in uncovered_bins]
    if not_decided:
        report_warnings.append(
            f"MAX_BINS = {MAX_BINS} left out {len(not_decided)} of {len(all_bins)} uncovered bins: {', '.join(not_decided[:10])}"
            f"{', and more' if len(not_decided) > 10 else ''}. Set it to None to decide them too."
        )
        logger.warning(report_warnings[-1])

    logger.info("Per-class rand variables: %s", class_rand_vars)
    if enum_groups:
        logger.info("Found %d typed enum group(s): %s", len(enum_groups), list(enum_groups.keys()))
    logger.info(
        "Total bins: %d | Starting at index %d ('%s')",
        len(uncovered_bins),
        start_index + 1,
        target_bin or "DONE",
    )

    return {
        "input_fingerprint": fingerprint,
        "rand_vars": rand_vars,
        "class_rand_vars": class_rand_vars,
        "class_hard_constraints": class_hard_constraints,
        "class_soft_constraints": class_soft_constraints,
        "class_dists": class_dists,
        "bin_dist_hints": bin_dist_hints,
        "coverpoints": coverpoints,
        "sequences": sequences,
        "bin_covered": bin_covered,
        "rtl_conditions": rtl_conditions,
        "ran_tests": ran_tests,
        "class_known_symbols": class_known_symbols,
        "class_files": class_files,
        "enum_groups": enum_groups,
        "enum_values": enum_values,
        "uncovered_bins": uncovered_bins,
        "not_decided_count": len(not_decided),
        "report_warnings": report_warnings,
        "current_bin_index": start_index,
        "target_bin": target_bin,
        "rag_context": "",
        "rag_chunks": [],
        "completed_results": completed_results,
        "validation_errors": [],
        "retry_count": 0,
        "rejected_answers": [],
    }

# ---------------------------------------------------------------------------
# 5. Node 2: RAG Retrieval & Constraint Generator
# ---------------------------------------------------------------------------
_retriever = None
_all_chunks: list[tuple[str, dict]] = []


def _get_retriever():
    """Open ChromaDB once and reuse it for all bins."""
    global _retriever, _all_chunks
    if _retriever is None:
        vectorstore = Chroma(
            persist_directory=str(CHROMA_DIR),
            embedding_function=OllamaEmbeddings(model=EMBEDDING_MODEL),
            collection_name=COLLECTION_NAME,
        )
        stored = vectorstore.get(include=["documents", "metadatas"])
        _all_chunks = [(text or "", meta or {}) for text, meta in zip(stored["documents"], stored["metadatas"])]
        _retriever = vectorstore.as_retriever(search_kwargs={"k": RETRIEVER_TOP_K})
    return _retriever


def _to_rag_chunks(chunks: list[dict]) -> list[dict]:
    """Keep what the source check needs from each spec chunk."""
    return [
        {
            "file": chunk["meta"].get("source", "unknown file"),
            "page": chunk["meta"].get("page", "N/A"),
            "text": chunk["text"],
            "exact_quote": chunk["quote"],
        }
        for chunk in chunks
    ]


def _is_setup_error(exc: Exception) -> bool:
    """Return True for errors that a retry cannot fix, e.g., a wrong API key or model name."""
    fatal_types = {"GoogleAuthenticationError", "GooglePermissionDeniedError", "GoogleModelNotFoundError"}
    return type(exc).__name__ in fatal_types or bool(re.search(r"API[ _]key not valid|API_KEY_INVALID", str(exc)))


def _call_failure(exc: Exception, rag_context: str, rag_chunks: list[dict]) -> dict:
    """Describe a failed call, so the validator can retry this bin without stopping the run."""
    return {
        "rag_context": rag_context,
        "rag_chunks": rag_chunks,
        "generated_constraint": {
            "llm_error": f"{type(exc).__name__}: {exc}",
            # ValueError covers malformed model output; everything else is a service problem
            "service_error": not isinstance(exc, ValueError) or _is_setup_error(exc),
            "setup_error": _is_setup_error(exc),
        },
    }


def generator_node(state: AgentState) -> dict:
    """Search the UCIe spec, then ask Gemini how to close one uncovered bin."""
    if same := _find_same_cause(state, _decide_by_rules(state, state["target_bin"])):
        logger.info("Bin '%s' has the same cause as '%s', so Gemini is not asked again.", state["target_bin"], same["target_bin"])
        update = {"generated_constraint": {"same_as": same}}
        if same["mode"] == "patch" and _all_chunks:
            update["rag_chunks"] = _to_rag_chunks(_find_exact_chunks(state, _all_chunks))
        return update
    recent = state["completed_results"][-MAX_SERVICE_FAILURES:]
    if len(recent) == MAX_SERVICE_FAILURES and all(res.get("service_error") for res in recent):
        failure = _call_failure(ConnectionError("Gemini or the spec search did not answer for the last bins"), "", [])
        failure["generated_constraint"]["no_retry"] = True
        return failure

    attempt = state["retry_count"] + 1
    block = state["block_name"]
    bin_idx = state["current_bin_index"] + 1
    total_bins = len(state["uncovered_bins"])

    # Respect Gemini Free Tier 15 RPM limit (2 calls per bin)
    last_failure = state["generated_constraint"] or {}
    if attempt > 1 and last_failure.get("service_error"):
        logger.info("Waiting %d s before trying the service again...", SERVICE_RETRY_DELAY_SEC)
        time.sleep(SERVICE_RETRY_DELAY_SEC)
    elif bin_idx > 1 or attempt > 1:
        time.sleep(RATE_LIMIT_DELAY_SEC)

    logger.info(
        "--- [Node 2] Running RAG & Generator (Bin %d/%d: '%s' | Attempt %d) ---",
        bin_idx,
        total_bins,
        state["target_bin"],
        attempt,
    )

    # 1. Retrieve relevant spec chunks on the first attempt; reuse cached context on retries
    if state["retry_count"] == 0 or not state["rag_context"]:
        clean_bin = re.sub(r"[\W_]+", " ", state["target_bin"].removesuffix("_bin")).strip()
        vars_hint = ", ".join(state["rand_vars"][:6])
        raw_query = f"hardware specification rules for {clean_bin} (signals: {vars_hint})"
        query = rewrite_query(raw_query)
        try:
            docs = _get_retriever().invoke(f"search_query: {query}")
        except Exception as exc:
            logger.error("Spec search failed for bin '%s': %s", state["target_bin"], exc)
            failure = _call_failure(exc, "", [])
            failure["generated_constraint"]["service_error"] = True
            return failure

        # The search by meaning can miss a page that names the bin, so add those pages first
        exact_chunks = _find_exact_chunks(state, _all_chunks)
        exact_quotes = {chunk["text"]: chunk["quote"] for chunk in exact_chunks}
        docs = [
            *(Document(page_content=chunk["text"], metadata=chunk["meta"]) for chunk in exact_chunks),
            *(doc for doc in docs if doc.page_content not in exact_quotes),
        ]

        rag_context = "\n\n---\n\n".join(f"{_describe_chunk(doc)}\n{doc.page_content}" for doc in docs)
        rag_chunks = _to_rag_chunks([
            {"text": doc.page_content, "meta": doc.metadata, "quote": exact_quotes.get(doc.page_content, "")}
            for doc in docs
        ])
        logger.info(
            "Retrieved %d chunk(s), %d by exact bin name: %s",
            len(docs),
            len(exact_chunks),
            [f"{doc.metadata.get('source', '?')} p.{doc.metadata.get('page', 'N/A')}" for doc in docs],
        )
    else:
        rag_context = state["rag_context"]
        rag_chunks = state["rag_chunks"]
        logger.info("Reusing cached RAG context for retry attempt %d.", attempt)

    # 2. Build class-scoped prompt with enum literals & existing hard constraints
    class_scope_text = "\n".join(
        f"- Class `{cls}`: rand vars = {vars_list}"
        + (
            f" | Set by every sequence (constraints on them have NO effect): {state['sequences']['fixed'][cls]}"
            if state["sequences"]["fixed"].get(cls)
            else ""
        )
        + (
            f" | Existing Hard Constraints (DO NOT contradict): {state['class_hard_constraints'][cls]}"
            if cls in state["class_hard_constraints"]
            else ""
        )
        + (
            f" | Existing Constraints containing `soft` (keep their non-soft statements valid): "
            f"{state['class_soft_constraints'][cls]}"
            if cls in state["class_soft_constraints"]
            else ""
        )
        for cls, vars_list in state["class_rand_vars"].items()
    )

    dist_text = "\n".join(
        f"- {d['dist_id']} (class {cls}) | variable: {d['variable']}"
        f" | condition: {d['condition'] or 'always'}"
        + (f" (never seen in this report: {sorted(unseen)})" if (unseen := _unreached_literals(state, cls, d)) else "")
        + " | weights: "
        + ", ".join(f"{it['item']} = {it['weight']}" for it in d["items"] if it["weight"] is not None)
        for cls, dists in state["class_dists"].items()
        for d in dists
    ) or "(none)"

    bin_parts = state["target_bin"].split(".", 2)
    bin_line = state["target_bin"]
    if len(bin_parts) == 3:
        bin_line += f" (covergroup `{bin_parts[0]}`, coverpoint `{bin_parts[1]}`, bin `{bin_parts[2]}`)"

    enum_line = _describe_enums(state)

    known_line = "".join(
        f"Other names already used in the constraints of `{cls}`: {names}\n"
        for cls, names in state["class_known_symbols"].items()
        if names
    )

    error_feedback = ""
    # A failed call says nothing about the generated code, so it is not shown to the model
    if state["validation_errors"] and not last_failure.get("llm_error"):
        joined_errors = "\n- ".join(state["validation_errors"])
        error_feedback = (
            f"\nYour previous answer (mode '{last_failure.get('mode')}') was rejected:\n- {joined_errors}\n"
            "Fix all errors strictly in this attempt.\n"
        )

    prompt = f"""
You are a Senior UVM Hardware Verification Engineer working on UCIe 3.0 Logical PHY ({block.split('/')[0].upper()} block).
Decide how to hit the target uncovered coverage bin, and explain why. A constraint controls the random values of ONE item, so it cannot create an order of values, and it cannot change a value that every sequence sets itself.

Target Uncovered Bin: {bin_line}
{_describe_facts(state, state['target_bin'])}

Available Sequence Item Classes (CHOOSE EXACTLY ONE class and ONLY use its variables):
{class_scope_text}

Declared Enum Types (STRICTLY use literals matching the variable's exact enum type):
{enum_line}
{known_line}
Reference Context (each part starts with its source file and RTL status):
{rag_context}
{error_feedback}
Existing hand-written `dist` weights you can patch:
{dist_text}

Choose `mode` first:
- "blocked": this is a cross bin, and one of the bins it needs was never hit itself. Put the full names (covergroup.coverpoint.bin) in `blocked_by`.
- "test": a constraint cannot hit it. The bin needs an order of values, or every sequence sets the value itself, or the parts of a cross were hit but not together. Put tests from the list that send it and are not in this report in `tests`. Leave `tests` empty if it needs more seeds or a new sequence.
- "review": a test in this report already sends the needed values, but the bin is still not hit, or the sequences send other values between two values that the bin needs one after the other. The sampling, the bin, or the sequence needs a check.
- "patch": the bin can be hit by a value that is already an item in one of the dists above. Return `weight_changes` with the item(s) to raise. Do NOT choose the new weight: it is computed automatically. NEVER choose an item whose weight is 0: the team disabled that value on purpose, so use "skip". Check that the dist condition fits the bin. Set `constraint_name` to the patched constraint.
- "new": a `rand` variable can hit the bin, and no dist above contains the needed value. Write one new constraint block in `sv_code`.
- "skip": nothing in this testbench can hit the bin (e.g., a DUT output), the value is disabled, or the bin depends on a feature the context marks as unimplemented.
Leave the fields of the other modes empty. Explain the decision in `reasoning` with the facts above and, when the Reference Context talks about this bin, with the UCIe rule.

Requirements:
1. For "patch" and "new", set `target_class` to ONE class from the list above and ONLY reference `rand` variables belonging to that single class.
2. NEVER mix variables from two different classes in the same constraint.
3. For enum variables, ALWAYS use the exact declared Enum Constants rather than guessing raw numbers.
4. NEVER contradict the Existing Hard Constraints of the chosen class.
5. Valid SystemVerilog syntax ONLY: NEVER put `;` inside `inside {{ ... }}`, NEVER write invalid literals like `011b` (use `3'b011`), and ensure value ranges `[lo:hi]` have `lo <= hi`.
6. Write every `dist` and every value assignment as `soft` (e.g., `soft x == VALUE;` or `soft x dist {{ ... }};`), so a test can override it with `randomize() with`. For a conditional statement use `(condition) -> {{ soft ...; }}`.
7. NEVER use a reset state as a value that applies while reset is deasserted.
8. Context with RTL status "unimplemented", under an "Unimplemented Features" heading, or in an "RTL Gap" note describes behaviour that this RTL does NOT have. NEVER write a constraint that depends on it. If the RTL status is "standard" or "not stated", do not claim that the RTL implements it.
9. In `spec_quotes`, copy word for word the sentence(s) of the Reference Context that talk about this exact bin (its signal, state, or value). Copy one continuous sentence, without "..." and without changing words. If the context only talks about other topics, return an empty list: a data pattern or a weight that exists only in the testbench has no spec page, and that is a correct answer.
10. NEVER write page numbers in `reasoning` or in `reason`. The page is found automatically from your quote.
""".strip()

    # 3. Call Gemini with Pydantic Structured Output
    try:
        llm = ChatGoogleGenerativeAI(model=LLM_MODEL, timeout=30, max_retries=2)
        structured_llm = llm.with_structured_output(ConstraintOutput)
        result: Optional[ConstraintOutput] = structured_llm.invoke(prompt)
        if result is None:
            raise ValueError("Gemini returned no structured output.")
    except Exception as exc:
        logger.error("Generator call failed for bin '%s': %s", state["target_bin"], exc)
        return _call_failure(exc, rag_context, rag_chunks)

    logger.info("Gemini chose mode '%s': %s", result.mode, " ".join(result.reasoning.split())[:200])

    return {
        "rag_context": rag_context,
        "rag_chunks": rag_chunks,
        "generated_constraint": result.model_dump(),
    }


# ---------------------------------------------------------------------------
# 6. Node 3: Strict Validator & Incremental Saver
# ---------------------------------------------------------------------------
def validator_and_saver_node(state: AgentState) -> dict:
    """Check the answer of Gemini with fixed rules, and save the result after every bin."""
    logger.info("--- [Node 3] Running Validator & Saver (Bin: '%s') ---", state["target_bin"])

    constraint_data = state["generated_constraint"] or {}
    rule = _decide_by_rules(state, state["target_bin"])
    same = constraint_data.get("same_as")
    if same:
        # The facts come from this bin; the decision comes from the bin with the same cause
        constraint_data = {**rule, **{key: same[key] for key in ("mode", "target_class", "constraint_name", "weight_changes")}}
        constraint_data["weight_changes"] = [dict(ch) for ch in same["weight_changes"]]
        if same["decided_by"] != "rule":
            constraint_data["reasoning"] = f"Same cause as {same['target_bin']}: {same['reasoning']}"

    sv_code = _soften_dists(constraint_data.get("sv_code", "").strip())
    target_class = (constraint_data.get("target_class") or "").strip()
    mode = constraint_data.get("mode", "new")
    weight_changes = constraint_data.get("weight_changes") or []

    # 1. The facts first, then the syntax and the names
    errors: list[str] = []
    if constraint_data.get("llm_error"):
        errors.append(f"LLM call failed: {constraint_data['llm_error']}")
    elif not same:
        errors = _check_against_rules(state, rule, constraint_data)
        if not (constraint_data.get("reasoning") or "").strip():
            errors.append("Explain the decision in `reasoning`.")
        if not errors and mode in {"patch", "new"}:
            if target_class not in state["class_rand_vars"]:
                errors.append(f"Invalid target_class '{target_class}'. Must be one of: {list(state['class_rand_vars'])}.")
            elif mode == "patch":
                _balance_weights([{"target_class": target_class, "weight_changes": weight_changes}], state["class_dists"])
                errors = _validate_weight_changes(state, target_class, weight_changes)
            else:
                errors = _check_new_code(state, target_class, sv_code)

    # 2. Retry same bin if validation failed and retries remain
    rejected = state["rejected_answers"]
    service_error = bool((same or constraint_data).get("service_error"))
    if errors:
        if not service_error:
            rejected = [*rejected, {"mode": constraint_data.get("mode"), "errors": errors}]
        new_retry_count = state["retry_count"] + 1
        logger.warning(
            "Validation failed for '%s' (%d error(s), retry %d/%d): %s",
            state["target_bin"],
            len(errors),
            new_retry_count,
            state["max_retries"],
            errors,
        )
        no_retry = constraint_data.get("setup_error") or constraint_data.get("no_retry")
        if new_retry_count < state["max_retries"] and not no_retry:
            return {
                "validation_errors": errors,
                "retry_count": new_retry_count,
                "rejected_answers": rejected,
            }

    if errors and rule:
        # Gemini gave no accepted answer, but the rules can decide this bin
        decided_by, status = "rule", MODE_STATUS[rule["mode"]]
        mode, sv_code, target_class = rule["mode"], "", rule.get("target_class", "")
        constraint_data = {**rule, **{k: v for k, v in constraint_data.items() if k in ("llm_error", "setup_error")}}
        weight_changes = rule.get("weight_changes", [])
    elif errors:
        decided_by, status = "none", "FAILED"
    else:
        decided_by = same["decided_by"] if same else "gemini_corrected" if rejected else "gemini"
        status = MODE_STATUS[mode]
    logger.info("Bin '%s' %s (mode: %s, decided by: %s).", state["target_bin"], status, mode, decided_by)

    bin_result = {
        "status": status,
        "target_class": target_class,
        "target_bin": state["target_bin"],
        "decided_by": decided_by,
        "attempts": state["retry_count"] + 1,
        "mode": mode,
        "weight_changes": weight_changes if status == "CHECKED" and mode == "patch" else [],
        "constraint_name": constraint_data.get("constraint_name"),
        "reasoning": constraint_data.get("reasoning"),
        "sv_code": sv_code,
    }
    if same:
        bin_result |= {"same_cause_as": same["target_bin"]}
    if rejected:
        bin_result["rejected_answers"] = rejected
    if service_error or status == "FAILED":
        bin_result |= {"errors": errors, "service_error": service_error}
    if rule:
        bin_result |= {"rule_mode": rule["mode"], "cause": rule["cause"]}
    if mode == "blocked":
        bin_result["blocked_by"] = (rule or constraint_data)["blocked_by"]
    if mode == "test":
        bin_result["tests"] = constraint_data.get("tests") or (rule or {}).get("tests", [])

    # A result cites a spec page only when Python found the quote on that page
    source = _build_source(state, constraint_data, "skip" if status == "FAILED" else mode, target_class)
    bin_result["source"] = source
    bin_result["reasoning"] = _remove_unverified_pages(bin_result["reasoning"] or "", source["spec_pages"])
    for change in bin_result["weight_changes"]:
        change["reason"] = _remove_unverified_pages(change["reason"], source["spec_pages"])
    logger.info(
        "Source: %s | spec: %s",
        source["testbench"],
        ", ".join(f"{p['file']} p.{p['page']}" for p in source["spec_pages"]) or "no page about this bin",
    )

    # 3. Record bin result & save immediately (Incremental Saving)
    updated_results = [*state["completed_results"], bin_result]
    _save_block_outputs(state, updated_results)

    # A wrong key or model name must be fixed first, so the run stops here
    if constraint_data.get("setup_error"):
        patch_results = [r for r in updated_results if r["status"] == "CHECKED" and r["mode"] == "patch"]
        _apply_weight_patches(state, patch_results)
        raise ServiceUnavailable(constraint_data["llm_error"])

    next_index = state["current_bin_index"] + 1

    update = {
        "completed_results": updated_results,
        "current_bin_index": next_index,
        "rag_context": "",
        "rag_chunks": [],
        "validation_errors": [],
        "retry_count": 0,
        "rejected_answers": [],
        "generated_constraint": None,
    }
    if next_index < len(state["uncovered_bins"]):
        update["target_bin"] = state["uncovered_bins"][next_index]
        logger.info("Next bin (%d/%d): '%s'", next_index + 1, len(state["uncovered_bins"]), update["target_bin"])
    return update


# ---------------------------------------------------------------------------
# 6.5 Node 4: Conflict Resolver & Merger (Cross-Bin Conflict Resolution)
# ---------------------------------------------------------------------------
def resolver_node(state: AgentState) -> dict:
    """Merge per-bin constraints per class into conflict-free `dist` constraints."""
    logger.info("--- [Node 4] Running Conflict Resolver (Block: %s) ---", state["block_name"].upper())

    block_output_dir = OUTPUT_DIR / state["block_name"]
    block_output_dir.mkdir(parents=True, exist_ok=True)
    results = state["completed_results"]
    checked = [r for r in results if r["status"] == "CHECKED"]

    # Weight edits are applied by Python; only new code goes to the LLM merge below
    _apply_weight_patches(state, [r for r in checked if r["mode"] == "patch"])
    code_results = [r for r in checked if r["mode"] == "new"]

    if not code_results:
        logger.info("No new constraint code to merge.")
        return {}

    classes = sorted({r.get("target_class", "general") for r in code_results})
    resolved_map: dict[str, dict] = {}

    for cls in classes:
        cls_results = [r for r in code_results if r.get("target_class", "general") == cls]
        cls_svh_path = block_output_dir / f"ai_constraints_{cls}.svh"

        # If only 1 bin exists for this class, no cross-bin conflict is possible
        if len(cls_results) <= 1:
            logger.info("Class '%s' has %d bin(s); no cross-bin merge needed.", cls, len(cls_results))
            _write_text(
                cls_svh_path, f"// Target Bin: {cls_results[0]['target_bin']}\n{cls_results[0]['sv_code']}\n"
            )
            continue

        time.sleep(RATE_LIMIT_DELAY_SEC)
        logger.info("Resolving conflicts across %d bin(s) for class '%s'...", len(cls_results), cls)

        hard_constraints = state["class_hard_constraints"].get(cls, [])
        per_bin_text = "\n".join(
            f"- Bin `{r['target_bin']}`: {r['sv_code']}" for r in cls_results
        )

        prompt = f"""
You are a Senior UVM Hardware Verification Engineer fixing SystemVerilog randomization conflicts.
In SystemVerilog, all active `constraint` blocks inside the same class are ANDed together during `randomize()`.
Having multiple constraints setting the same variable to different values (e.g., `x == A` and `x == B`) causes an immediate Randomization Failure.

Target Class: `{cls}`
Allowed `rand` Variables: {state['class_rand_vars'][cls]}
Existing Hard Constraints in `{cls}` (NEVER contradict these): {hard_constraints}
Declared Enum Types:
{_describe_enums(state)}

Individual Per-Bin Constraints to Merge:
{per_bin_text}

Requirements:
1. Merge all constraints targeting the same variable into ONE conflict-free `constraint c_ai_{cls}_resolved {{ ... }}` block using weighted `dist` so every target bin gets hit across randomization iterations.
2. Preserve EVERY SINGLE enum literal and value from ALL Individual Per-Bin Constraints above — NEVER drop, omit, or replace any value (e.g., if a bin uses `inside {{ A, B }}`, BOTH `A` and `B` MUST appear in the final `dist`).
3. Do NOT repeat or copy Existing Hard Constraints that are already declared in `{cls}`. Only reference them via `->` implication when needed to avoid contradicting them (e.g., `(condition) -> {{ ... }}`).
4. ONLY use declared `rand` variables of `{cls}` and exact declared enum literals.
   Make every `dist` and every implied value assignment `soft`, so tests can override them with `randomize() with`.
   Exception to rule 2: NEVER list a reset state in a `dist` that is active when reset is deasserted.
5. Format the output as clean, readable multi-line SystemVerilog with 4-space indentation (each statement and `dist` entry on its own line). Output pure constraint code with no markdown backticks.
""".strip()

        try:
            llm = ChatGoogleGenerativeAI(model=RESOLVER_MODEL, timeout=90, max_retries=2)
            structured_llm = llm.with_structured_output(ResolvedClassConstraint)
            resolved: Optional[ResolvedClassConstraint] = structured_llm.invoke(prompt)
            if resolved is None:
                raise ValueError("Gemini returned no structured output.")
        except Exception as exc:
            logger.error("Resolver call failed for class '%s': %s", cls, exc)
            _write_unresolved_placeholder(cls_svh_path, cls, f"{type(exc).__name__}: {exc}")
            continue
        merged_code = _soften_dists(resolved.merged_sv_code.strip())

        # The merged code must pass the same checks as the code of a single bin
        if errors := _check_new_code(state, cls, merged_code):
            logger.warning("Resolver output for '%s' failed the static check: %s", cls, errors)
            _write_unresolved_placeholder(cls_svh_path, cls, f"Merged code failed the static check: {errors}")
            continue

        # Overwrite ai_constraints_<cls>.svh with the conflict-free merged constraint
        covered_bins = ", ".join(r["target_bin"] for r in cls_results)
        header = (
            "// Auto-generated & Conflict-Resolved by UCIe 3.0 Verification Agent\n"
            f"// Block: {state['block_name'].upper()} | Class: {cls} | "
            f"Merged {len(cls_results)} bin(s): {covered_bins}\n"
            f"// Resolution Summary: {' '.join(resolved.resolution_summary.split())}\n\n"
        )
        _write_text(cls_svh_path, header + merged_code + "\n")
        resolved_map[cls] = {**resolved.model_dump(), "merged_sv_code": merged_code}
        logger.info("Conflict-free constraints saved for '%s' -> %s", cls, cls_svh_path)

    # Append resolution summary to ai_report.json
    json_path = block_output_dir / "ai_report.json"
    if json_path.exists() and resolved_map:
        _update_report(json_path, "resolved_constraints", resolved_map)

    return {}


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
    """Compile the 4-node cyclic LangGraph workflow (Parser -> Generator -> Validator -> Resolver)."""
    workflow = StateGraph(AgentState)

    workflow.add_node("parser", parser_node)
    workflow.add_node("generator", generator_node)
    workflow.add_node("validator", validator_and_saver_node)
    workflow.add_node("resolver", resolver_node)

    workflow.add_edge(START, "parser")
    workflow.add_conditional_edges(
        "parser",
        lambda s: "done" if s["current_bin_index"] >= len(s["uncovered_bins"]) else "run",
        {"run": "generator", "done": "resolver"},
    )
    workflow.add_edge("generator", "validator")

    workflow.add_conditional_edges(
        "validator",
        should_continue,
        {
            "retry": "generator",
            "next_bin": "generator",
            "done": "resolver",
        },
    )
    workflow.add_edge("resolver", END)

    return workflow.compile()


def _compute_recursion_limit(cov_file: Path, max_retries: int) -> int:
    """Worst case: parser + (generator + validator) per attempt per bin + resolver."""
    bins = _extract_uncovered_bins(_read_text(cov_file)[0].replace("\r\n", "\n"))
    if MAX_BINS is not None:
        bins = bins[:MAX_BINS]
    return 2 * len(bins) * max_retries + 2 + RECURSION_MARGIN


def _discover_runs(input_dir: Path) -> list[tuple[str, list[str], Path]]:
    """Return (output name, sv files, coverage report) for every block folder that is ready to run."""
    if not input_dir.exists():
        logger.warning("Input folder '%s' was not found.", input_dir.resolve())
        return []

    folders = sorted(p for p in input_dir.iterdir() if p.is_dir() and not p.name.startswith("."))
    # Files placed directly in inputs/ still run as one block, as in the previous version
    if any(p.suffix.lower() in {".sv", ".svh", ".txt"} for p in input_dir.iterdir() if p.is_file()):
        folders.insert(0, input_dir)

    runs: list[tuple[str, list[str], Path]] = []
    for folder in folders:
        # Empty files count as missing
        files = sorted(p for p in folder.iterdir() if p.is_file() and p.stat().st_size > 0)
        sv_files = [str(p) for p in files if p.suffix.lower() in {".sv", ".svh"}]
        cov_files = [p for p in files if p.suffix.lower() == ".txt"]

        missing = [
            label
            for label, found in ((".sv/.svh files", sv_files), ("coverage .txt report", cov_files))
            if not found
        ]
        if missing:
            logger.warning("Skipping '%s': it has no %s.", folder, " and no ".join(missing))
            continue

        for cov_file in cov_files:
            name = cov_file.stem if folder == input_dir else f"{folder.name}/{cov_file.stem}"
            runs.append((name, sv_files, cov_file))
    return runs


def _check_setup() -> Optional[str]:
    """Return a message that says what to fix, or None when all services are ready."""
    if not (os.getenv("GOOGLE_API_KEY") or os.getenv("GEMINI_API_KEY")):
        return "GOOGLE_API_KEY is missing. Add it to the .env file."
    if not CHROMA_DIR.exists():
        return f"The spec database '{CHROMA_DIR.resolve()}' was not found. Run rag_setup.py first."
    try:
        docs = _get_retriever().invoke("search_query: link training state machine")
    except Exception as exc:
        return (
            f"The spec database cannot be searched ({type(exc).__name__}: {exc}). "
            f"Check that Ollama is running and that 'ollama pull {EMBEDDING_MODEL}' was done, "
            "then run rag_setup.py if the problem stays."
        )
    if not docs:
        return "The spec database is empty. Run rag_setup.py first."
    return None


def main() -> None:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")  # Windows consoles cannot print every character

    runs = _discover_runs(INPUT_DIR)
    if not runs:
        logger.warning(
            "Nothing to run. Put the .sv/.svh files and the coverage .txt report of each block "
            "in its own folder, e.g., '%s' or '%s'.",
            INPUT_DIR / "tx",
            INPUT_DIR / "sideband",
        )
        return

    problem = _check_setup()
    if problem:
        logger.error("The agent did not start: %s", problem)
        return

    app = build_graph()
    summary: list[str] = []
    for block_name, sv_files, cov_file in runs:
        logger.info("==========================================")
        logger.info("Starting Verification Pipeline for: %s (%d .sv/.svh file(s))", block_name.upper(), len(sv_files))
        logger.info("==========================================")

        # The parser node fills the rest of the state
        initial_state = {
            "block_name": block_name,
            "sv_file_paths": sv_files,
            "cov_file_path": str(cov_file),
            "generated_constraint": None,
            "max_retries": 3,
        }

        try:
            limit = _compute_recursion_limit(cov_file, initial_state["max_retries"])
            app.invoke(initial_state, config={"recursion_limit": limit})
        except SkipBlock as exc:
            logger.warning("Skipping '%s': %s", block_name, exc)
            summary.append(f"{block_name}: SKIPPED - {exc}")
        except ServiceUnavailable as exc:
            logger.error("Stopped at '%s' because a service is not working: %s", block_name, exc)
            summary.append(f"{block_name}: STOPPED EARLY - finished bins are saved; run again to continue")
            break  # the other blocks need the same services
        except KeyboardInterrupt:
            summary.append(f"{block_name}: STOPPED BY USER - finished bins are saved; run again to continue")
            break
        except Exception as exc:
            logger.exception("Pipeline failed for '%s'", block_name)
            summary.append(f"{block_name}: ERROR - {type(exc).__name__}: {exc}")
        else:
            report = json.loads((OUTPUT_DIR / block_name / "ai_report.json").read_text(encoding="utf-8"))
            summary.append(
                f"{block_name}: "
                + ", ".join(f"{report[f'{status.lower()}_bins']} {status}" for status in RESULT_STATUSES)
                + f" -> {OUTPUT_DIR / block_name}"
            )
            who = report["decided_by"]
            summary.append(
                f"    Decisions: {who['gemini']['decisions']} by Gemini, "
                f"{who['gemini_corrected']['decisions']} by Gemini after a correction, {who['rule']['decisions']} by the rules"
            )
            summary.extend(f"    WARNING: {warning}" for warning in report["warnings"])
            causes = sorted(report["causes"].items(), key=lambda entry: -len(entry[1]))
            summary.extend(f"    {len(bins)} bin(s): {cause}" for cause, bins in causes[:5])
            for svh_path in sorted((OUTPUT_DIR / block_name).glob("ai_constraints_*.svh")):
                if svh_path.read_text(encoding="utf-8").startswith("// UNRESOLVED"):
                    summary.append(f"    NOT MERGED: '{svh_path.name}' has no constraints yet; run again to retry")
            if unanswered := sum(bool(r.get("service_error")) for r in report["results"]):
                summary.append(f"    {unanswered} bin(s) got no answer from Gemini because of a service error; run again to retry them")
                break  # the other blocks need the same services

    logger.info("=============== SUMMARY ===============")
    for line in summary:
        logger.info(line)


if __name__ == "__main__":
    main()