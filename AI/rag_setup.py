"""
UCIe 3.0 Verification Agent - Knowledge Base Setup:
Index the files in ./specs into ChromaDB with source, page, section, block, and
RTL-status metadata. Only new, changed, or removed files are processed on each run.
"""

import hashlib
import json
import logging
import os
import re
import sys
import time
from pathlib import Path

from dotenv import load_dotenv
from langchain_chroma import Chroma
from langchain_core.documents import Document
from langchain_google_genai import ChatGoogleGenerativeAI
from langchain_ollama import OllamaEmbeddings
from langchain_text_splitters import RecursiveCharacterTextSplitter
from pypdf import PdfReader

logging.basicConfig(
    level=logging.WARNING,
    format="%(asctime)s | %(levelname)s | %(message)s",
)
logger = logging.getLogger(__name__)
logger.setLevel(logging.INFO)

EMBEDDING_MODEL = "nomic-embed-text"
LLM_MODEL = "gemini-3.5-flash-lite"
CHROMA_PERSIST_DIR = Path("./ucie_chroma_db")
COLLECTION_NAME = "ucie_spec_rules"
SPECS_DIR = Path("./specs")

CHUNK_SIZE = 1000
CHUNK_OVERLAP = 200
BATCH_SIZE = 100
RETRIEVER_TOP_K = 5
FORCE_REBUILD = False
MIN_CHUNK_CHARS = 80
INDEX_VERSION = "3"  # Change this when the chunking or metadata rules change, to re-index all files
MANIFEST_PATH = CHROMA_PERSIST_DIR / "index_manifest.json"

# The first pattern that matches the file name decides the `block` metadata; otherwise "general"
BLOCK_PATTERNS = [
    (r"sideband|\bsb\b|\bch7\b", "sideband"),
    (r"\bltsm\b", "ltsm"),
    (r"\btx\b", "tx"),
    (r"\brdi\b|\bdut io\b", "rdi"),
]

# Headings that separate standard text from RTL text (used in LTSM NOTES and similar files)
# A new state title (e.g., "SBINIT STATE") ends the status of the previous state
STATE_HEADING_RE = re.compile(r"^\W*[A-Z][A-Z0-9_./]+ (?i:(?:sub-?)?state)\W*$")
STATUS_HEADINGS = [
    (re.compile(r"^\W*(?:(?:unimplemented|unsupported|missing) features?|missing)\W*$", re.I), "unimplemented"),
    (re.compile(r"^\W*(?:(?:implemented|supported)(?: rtl)? features?(?: in rtl)?|implemented rtl|rtl implementation)\W*$", re.I), "implemented"),
    (re.compile(r"^\W*(?:ucie )?standard re\w+\W*$", re.I), "standard"),
]
OFFICIAL_SPEC_RE = re.compile(r"(?m)^UCIe Specification Revision")
RTL_GAP_RE = re.compile(r"\bRTL (?:Gap|Reality)\b|\bnot implemented in (?:the |this )?(?:project|RTL)\b", re.I)
TOC_LINE_RE = re.compile(r"\.{4,}\s*\d+\s*$")

HEADER_FOOTER_PATTERNS = [
    r"(?m)^UCIe Specification Revision 3\.0,\s*Version 1\.0(?:\s+\d+)?\s*$",
    r"(?m)^August 5,\s*2025.*$",
    r"(?m)^Property of Universal Chiplet Interconnect Express \(UCIe\).*$",
    r"(?m)^\d{1,3}\s*$",
]

SECTION_HEADING_RE = re.compile(
    r"^(?P<num>(?:[1-9]|1[01])(?:\.\d+)+)\s+(?P<title>(?!.*\.\.)[A-Z][A-Za-z0-9 ./\-()]{2,80})$"
)
BLOCKED_TITLE_TOKENS = ("GT/s", "MHz", "GHz", "Version", "Revision", "Table ", "Figure ")


class SetupError(Exception):
    """Something outside the code must be fixed first, e.g., Ollama is not running."""


def _is_toc_or_index_page(text: str) -> bool:
    """Detect Table of Contents, Figures, or Tables index pages to exclude from RAG."""
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    if not lines:
        return True
    if lines[0] in {"Contents", "Table of Contents", "Figures", "Tables"}:
        return True
    # Continuation pages have no title, but most of their lines end with "..... 25"
    return sum(bool(TOC_LINE_RE.search(line)) for line in lines) > len(lines) / 2


def _clean_page_text(text: str) -> str:
    """Remove repeated UCIe spec headers/footers and normalize split section headings."""
    for pattern in HEADER_FOOTER_PATTERNS:
        text = re.sub(pattern, "", text)
    text = re.sub(
        r"(?m)^((?:[1-9]|1[01])(?:\.\d+)+)\s*\n((?!.*\.\.)[A-Z][A-Za-z0-9 ./\-()]{2,80})$",
        r"\1 \2",
        text,
    )
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def _detect_block(source: str) -> str:
    """Infer the design block (tx, sideband, ltsm, rdi, general) from the file name."""
    name = " ".join(re.split(r"[^a-z0-9]+", source.lower()))
    return next((block for pattern, block in BLOCK_PATTERNS if re.search(pattern, name)), "general")


def _line_status(line: str) -> str | None:
    """Return the RTL status announced by a heading line, or None for any other line."""
    return next((status for pattern, status in STATUS_HEADINGS if pattern.match(line.strip())), None)


def _split_by_status(pages: list[Document]) -> list[Document]:
    """Cut pages at status and section headings, so one chunk never mixes two statuses."""
    segments: list[Document] = []
    status: str | None = None  # carried over to the next page until another heading appears

    for page in pages:
        lines: list[str] = []

        def close_segment() -> None:
            text = "\n".join(lines).strip()
            if text:
                metadata = {**page.metadata, **({"status": status} if status else {})}
                segments.append(Document(page_content=text, metadata=metadata))
            lines.clear()

        for line in page.page_content.splitlines():
            new_status = _line_status(line)
            if new_status or SECTION_HEADING_RE.match(line.strip()) or STATE_HEADING_RE.match(line):
                close_segment()
                status = new_status  # a new section has no status until its first status heading
            lines.append(line)
        close_segment()
    return segments


def _merge_small_chunks(chunks: list[Document]) -> list[Document]:
    """Join very small chunks with a neighbour from the same page and status."""
    merged: list[Document] = []
    for chunk in chunks:
        previous = merged[-1] if merged else None
        is_small = previous is not None and (
            len(chunk.page_content) < MIN_CHUNK_CHARS or len(previous.page_content) < MIN_CHUNK_CHARS
        )
        if is_small and previous.metadata == chunk.metadata:
            previous.page_content = f"{previous.page_content}\n{chunk.page_content}"
        else:
            merged.append(chunk)
    return merged


def _update_section_hierarchy(text: str, hierarchy: dict[int, str]) -> str:
    """Update active section breadcrumb from headings found in text."""
    for raw_line in text.splitlines():
        line = raw_line.strip()
        match = SECTION_HEADING_RE.match(line)
        if not match:
            continue
        title = match.group("title").strip()
        if title.endswith(".") or any(tok in title for tok in BLOCKED_TITLE_TOKENS):
            continue
        num = match.group("num")
        depth = 1 if num.endswith(".0") else len(num.split("."))
        hierarchy[depth] = f"{num} {title}"
        for deeper in [k for k in hierarchy if k > depth]:
            del hierarchy[deeper]
    return " > ".join(hierarchy[k] for k in sorted(hierarchy))


def _load_pages(file_path: Path, source: str) -> list[Document]:
    """Read one PDF or text file into page documents, without index and empty pages."""
    if file_path.suffix.lower() == ".pdf":
        logger.info("Loading PDF: '%s'...", source)
        reader = PdfReader(str(file_path))
        raw_pages: list[str] = []
        for page_num, page in enumerate(reader.pages, start=1):
            try:
                raw_pages.append(page.extract_text() or "")
            except Exception as exc:
                logger.warning("Skipping unreadable page %d of '%s': %s", page_num, source, exc)
                raw_pages.append("")
        # Official spec pages carry no status headings: the whole file is standard text
        is_official = any(OFFICIAL_SPEC_RE.search(text) for text in raw_pages[:20])

        pages: list[Document] = []
        for page_num, raw_text in enumerate(raw_pages, start=1):
            if _is_toc_or_index_page(raw_text):
                continue
            cleaned_text = _clean_page_text(raw_text)
            if cleaned_text:
                metadata = {"source": source, "page": page_num}
                if is_official:
                    metadata["status"] = "standard"
                pages.append(Document(page_content=cleaned_text, metadata=metadata))

        logger.info(
            "Loaded %d content pages from '%s' (skipped %d TOC/index/empty pages out of %d).",
            len(pages),
            source,
            len(raw_pages) - len(pages),
            len(raw_pages),
        )
        return pages

    raw_bytes = file_path.read_bytes()
    is_utf16 = raw_bytes.startswith((b"\xff\xfe", b"\xfe\xff"))
    if b"\x00" in raw_bytes[:1024] and not is_utf16:
        logger.warning("Skipping binary file '%s'. Convert Word/PowerPoint files to PDF first.", source)
        return []
    raw_text = raw_bytes.decode("utf-16" if is_utf16 else "utf-8-sig", errors="ignore").strip()
    if not raw_text:
        return []
    logger.info("Loading text file: '%s'...", source)
    return [Document(page_content=raw_text, metadata={"source": source, "page": 1})]


def load_and_split_file(file_path: Path, source: str) -> list[Document]:
    """Turn one file into chunks with source, page, section, block, and status metadata."""
    pages = _load_pages(file_path, source)
    if any(_line_status(line) for page in pages for line in page.page_content.splitlines()):
        pages = _split_by_status(pages)

    splitter = RecursiveCharacterTextSplitter(chunk_size=CHUNK_SIZE, chunk_overlap=CHUNK_OVERLAP)
    block = _detect_block(source)
    is_pdf = file_path.suffix.lower() == ".pdf"
    hierarchy: dict[int, str] = {}
    chunks: list[Document] = []
    dropped = 0

    for chunk in _merge_small_chunks(splitter.split_documents(pages)):
        content = chunk.page_content.strip()
        section_path = _update_section_hierarchy(content, hierarchy) if is_pdf else ""
        if len(content) < MIN_CHUNK_CHARS:
            dropped += 1  # a lone heading or label; it still updated the section path above
            continue

        chunk.metadata["block"] = block
        if RTL_GAP_RE.search(content):
            chunk.metadata["rtl_gap"] = True
        if section_path:
            chunk.metadata["section"] = section_path
            content = f"[Section: {section_path}]\n{content}"
        chunk.page_content = content
        chunks.append(chunk)

    logger.info(
        "Split '%s' into %d chunk(s) (block: %s, dropped %d under %d characters).",
        source, len(chunks), block, dropped, MIN_CHUNK_CHARS,
    )
    return chunks


def _file_hash(file_path: Path) -> str:
    """Hash the file content together with the settings that change its chunks."""
    settings = f"{INDEX_VERSION}|{EMBEDDING_MODEL}|{CHUNK_SIZE}|{CHUNK_OVERLAP}|{MIN_CHUNK_CHARS}"
    return hashlib.sha256(settings.encode("utf-8") + file_path.read_bytes()).hexdigest()


def _read_manifest() -> dict[str, str]:
    """Return {source: file hash} for every file that was indexed completely."""
    try:
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        return manifest if isinstance(manifest, dict) else {}
    except (OSError, ValueError):
        return {}


def _write_manifest(manifest: dict[str, str]) -> None:
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")


def _embed_chunks(embeddings: OllamaEmbeddings, chunks: list[Document]) -> list[list[float]]:
    """Embed the chunks of one file in batches, with retries. Nothing is saved here."""
    total_chunks = len(chunks)
    all_vectors: list[list[float]] = []
    for i in range(0, total_chunks, BATCH_SIZE):
        batch = chunks[i : i + BATCH_SIZE]
        embed_inputs = [f"search_document: {doc.page_content}" for doc in batch]
        source = batch[0].metadata["source"]

        problem = ""
        for attempt in range(1, 4):
            try:
                vectors = embeddings.embed_documents(embed_inputs)
                if len(vectors) == len(batch) and all(vectors):
                    break
                problem = "some embeddings are missing"
            except Exception as exc:
                problem = f"{type(exc).__name__}: {exc}"
            logger.warning(
                "'%s' chunks %d->%d failed (attempt %d/3): %s", source, i + 1, i + len(batch), attempt, problem
            )
            time.sleep(5 * attempt)
        else:
            raise SetupError(
                f"Embedding '{source}' failed 3 times ({problem}). Check Ollama, then run the script again; "
                "finished files are kept."
            )
        all_vectors.extend(vectors)
        logger.info("Embedded '%s' %d -> %d / %d", source, i + 1, i + len(batch), total_chunks)
    return all_vectors


def _store_file(collection, source: str, chunks: list[Document], vectors: list[list[float]]) -> None:
    """Replace all stored chunks of one file."""
    collection.delete(where={"source": source})
    for i in range(0, len(chunks), BATCH_SIZE):
        batch = chunks[i : i + BATCH_SIZE]
        collection.upsert(
            ids=[f"{source}::{idx}" for idx in range(i, i + len(batch))],
            embeddings=vectors[i : i + BATCH_SIZE],
            documents=[doc.page_content for doc in batch],
            metadatas=[doc.metadata for doc in batch],
        )


def sync_vector_store(force_rebuild: bool = False) -> Chroma:
    """Make ChromaDB match the specs folder: add new files, refresh changed ones, remove the rest."""
    if not SPECS_DIR.exists():
        raise SetupError(f"The specs folder '{SPECS_DIR.resolve()}' was not found.")
    files = {
        p.relative_to(SPECS_DIR).as_posix(): p
        for p in sorted(SPECS_DIR.rglob("*"))
        # Hidden files and "~$..." lock files of open Office documents are not specs
        if p.is_file() and not p.name.startswith((".", "~$")) and p.name.lower() not in {"thumbs.db", "desktop.ini"}
    }
    if not files:
        raise SetupError(f"The specs folder '{SPECS_DIR.resolve()}' is empty.")

    embeddings = OllamaEmbeddings(model=EMBEDDING_MODEL)
    try:
        embeddings.embed_query("search_query: connection test")
    except Exception as exc:
        raise SetupError(
            f"Ollama is not ready ({type(exc).__name__}: {exc}). Start Ollama and run "
            f"'ollama pull {EMBEDDING_MODEL}'. The database was not changed."
        ) from exc

    vector_store = Chroma(
        persist_directory=str(CHROMA_PERSIST_DIR),
        embedding_function=embeddings,
        collection_name=COLLECTION_NAME,
    )
    collection = vector_store._collection

    # Databases built by the old script have no manifest, so each file is indexed again once
    manifest = {} if force_rebuild or collection.count() == 0 else _read_manifest()
    stored_sources = {meta.get("source") for meta in collection.get(include=["metadatas"])["metadatas"]}
    for source in sorted(stored_sources - set(files), key=str):
        logger.info("'%s' is no longer in the specs folder; removing its chunks.", source)
        collection.delete(where={"source": source})
    manifest = {source: file_hash for source, file_hash in manifest.items() if source in files}

    problems: list[str] = []
    for source, path in files.items():
        try:
            file_hash = _file_hash(path)
            if manifest.get(source) == file_hash and source in stored_sources:
                logger.info("'%s' is unchanged; skipped.", source)
                continue
            chunks = load_and_split_file(path, source)
        except Exception as exc:
            # One damaged, locked, or encrypted file must not stop the others
            problems.append(f"'{source}' could not be read ({type(exc).__name__}: {exc})")
            continue
        if not chunks:
            problems.append(f"'{source}' has no readable text (scanned PDF, Office file, or almost empty file)")
            continue

        vectors = _embed_chunks(embeddings, chunks)
        manifest.pop(source, None)
        _write_manifest(manifest)  # until the new chunks are complete, this file counts as not indexed
        _store_file(collection, source, chunks, vectors)
        manifest[source] = file_hash
        _write_manifest(manifest)  # saved per file, so an interrupted run continues from here
    _write_manifest(manifest)

    for problem in problems:
        logger.warning("NOT INDEXED: %s. Older chunks of this file, if any, were kept.", problem)
    total = collection.count()
    if total == 0:
        raise SetupError("No file could be indexed, so the database is empty.")
    logger.info(
        "ChromaDB is ready at '%s': %d chunk(s), %d of %d file(s) indexed.",
        CHROMA_PERSIST_DIR, total, len(manifest), len(files),
    )
    return vector_store


def rewrite_query(raw_query: str) -> str:
    """Fix typos, expand UCIe 3.0 acronyms, and enrich query for better RAG retrieval."""
    prompt = (
        "You are a UCIe 3.0 hardware specification search assistant.\n"
        "Rewrite the search query below to maximize semantic retrieval accuracy in the UCIe 3.0 Specification PDF.\n"
        "RULES:\n"
        "1. Fix all spelling mistakes and typos.\n"
        "2. Expand UCIe acronyms while keeping the acronym (e.g., LTSM -> Link Training State Machine (LTSM), "
        "SB -> Sideband, MB -> Mainband, MPM -> Management Port Message, PM -> Power Management).\n"
        "3. Stay STRICTLY within the asked layer/section/block. Do NOT add unrelated layers "
        "(e.g., do not add Protocol Layer or D2D Adapter if the query is about LTSM/Physical Layer).\n"
        "4. Keep the rewritten query concise (max 15 words) using exact UCIe 3.0 spec terms "
        "(e.g., RESET, SBINIT, MBINIT, MBTRAIN, PHYRETRAIN, TRAINERROR, exit conditions).\n"
        "5. Return ONLY the rewritten query as a single plain-text line. No quotes, no markdown, no explanation.\n\n"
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


def verify_pipeline(vector_store: Chroma) -> None:
    """Runs a smoke test on both ChromaDB retrieval and Gemini LLM connectivity."""
    raw_query = "In LTSM scetion what are the different exit States scenerios?"
    enhanced_query = rewrite_query(raw_query)

    retriever = vector_store.as_retriever(search_kwargs={"k": RETRIEVER_TOP_K})
    retrieved_docs = retriever.invoke(f"search_query: {enhanced_query}")

    for idx, doc in enumerate(retrieved_docs, start=1):
        page_num = doc.metadata.get("page", "N/A")
        section = doc.metadata.get("section", "N/A")
        clean_text = re.sub(r"^\[Section:[^\]]+\]\s*", "", doc.page_content)
        preview = re.sub(r"\s+", " ", clean_text)[:140].strip()
        logger.info(
            "  #%d | %s p.%s | block: %s | status: %s | %s -> %s...",
            idx,
            doc.metadata.get("source", "N/A"),
            page_num,
            doc.metadata.get("block", "N/A"),
            doc.metadata.get("status", "not stated"),
            section,
            preview,
        )

    try:
        llm = ChatGoogleGenerativeAI(model=LLM_MODEL, timeout=30, max_retries=2)
        response = llm.invoke("Reply with 'Gemini API Connected' and nothing else.")
        logger.info("LLM Connectivity Check: %s", response.text)
    except Exception as exc:
        logger.warning(
            "The database is ready, but Gemini did not answer (%s: %s). Fix this before running agent_graph.py.",
            type(exc).__name__, exc,
        )


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")  # Windows consoles cannot print every character

    load_dotenv()
    if not (os.getenv("GOOGLE_API_KEY") or os.getenv("GEMINI_API_KEY")):
        logger.warning("GOOGLE_API_KEY is missing. Indexing works without it, but agent_graph.py needs it.")
    try:
        vector_store = sync_vector_store(force_rebuild=FORCE_REBUILD)
        verify_pipeline(vector_store)
    except SetupError as exc:
        logger.error("Stopped: %s", exc)
        return 1
    except KeyboardInterrupt:
        logger.warning("Stopped by user. Finished files are saved; run again to continue.")
        return 1
    except Exception:
        logger.exception("Unexpected error. Finished files are saved; run again to continue.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
