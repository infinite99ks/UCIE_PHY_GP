import logging
import os
import re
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

HEADER_FOOTER_PATTERNS = [
    r"(?m)^UCIe Specification Revision 3\.0,\s*Version 1\.0(?:\s+\d+)?\s*$",
    r"(?m)^August 5,\s*2025.*$",
    r"(?m)^Property of Universal Chiplet Interconnect Express \(UCIe\).*$",
    r"(?m)^\d{1,3}\s*$",
]

SECTION_HEADING_RE = re.compile(
    r"^(?P<num>(?:[1-9]|1[01])(?:\.\d+)+)\s+(?P<title>[A-Z][A-Za-z0-9 /\-()]{2,80})$"
)
BLOCKED_TITLE_TOKENS = ("GT/s", "MHz", "GHz", "Version", "Revision", "Table ", "Figure ")


def load_environment() -> None:
    """Loads environment variables from .env and validates required keys."""
    load_dotenv()
    if not os.getenv("GOOGLE_API_KEY"):
        raise EnvironmentError(
            "GOOGLE_API_KEY is missing. Please add it to your .env file."
        )


def _is_toc_or_index_page(text: str) -> bool:
    """Detect Table of Contents, Figures, or Tables index pages to exclude from RAG."""
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    if not lines:
        return True
    return lines[0] in {"Contents", "Figures", "Tables"}


def _clean_page_text(text: str) -> str:
    """Remove repeated UCIe spec headers/footers and normalize split section headings."""
    for pattern in HEADER_FOOTER_PATTERNS:
        text = re.sub(pattern, "", text)
    text = re.sub(
        r"(?m)^((?:[1-9]|1[01])(?:\.\d+)+)\s*\n([A-Z][A-Za-z0-9 /\-()]{2,80})$",
        r"\1 \2",
        text,
    )
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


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


def load_and_split_specs(specs_dir: Path) -> list[Document]:
    """Loads all supported spec files (PDF and text-based) from specs_dir into section-aware chunks."""
    if not specs_dir.exists():
        raise FileNotFoundError(f"Specs directory not found at: {specs_dir}")

    all_files = sorted(p for p in specs_dir.rglob("*") if p.is_file())
    if not all_files:
        raise FileNotFoundError(f"No files found inside: {specs_dir}")

    text_splitter = RecursiveCharacterTextSplitter(
        chunk_size=CHUNK_SIZE,
        chunk_overlap=CHUNK_OVERLAP,
    )
    enriched_chunks: list[Document] = []
    processed_count = 0

    for file_path in all_files:
        suffix = file_path.suffix.lower()
        pages: list[Document] = []

        if suffix == ".pdf":
            logger.info("Loading PDF: '%s'...", file_path)
            reader = PdfReader(str(file_path))
            skipped_index_pages = 0

            for page_num, page in enumerate(reader.pages, start=1):
                raw_text = page.extract_text() or ""
                if _is_toc_or_index_page(raw_text):
                    skipped_index_pages += 1
                    continue
                cleaned_text = _clean_page_text(raw_text)
                if cleaned_text:
                    pages.append(
                        Document(
                            page_content=cleaned_text,
                            metadata={"source": file_path.name, "page": page_num},
                        )
                    )

            logger.info(
                "Loaded %d content pages from '%s' (skipped %d TOC/index/empty pages out of %d).",
                len(pages),
                file_path.name,
                skipped_index_pages,
                len(reader.pages),
            )
        else:
            try:
                raw_bytes = file_path.read_bytes()
                if b"\x00" in raw_bytes[:1024]:
                    logger.warning("Skipping binary file: '%s'", file_path.name)
                    continue
                raw_text = raw_bytes.decode("utf-8", errors="ignore").strip()
            except Exception as exc:
                logger.warning("Skipping unreadable file '%s': %s", file_path.name, exc)
                continue

            if not raw_text:
                continue

            logger.info("Loading text file: '%s'...", file_path)
            pages.append(
                Document(
                    page_content=raw_text,
                    metadata={"source": file_path.name, "page": 1},
                )
            )

        raw_chunks = text_splitter.split_documents(pages)
        hierarchy: dict[int, str] = {}
        for chunk in raw_chunks:
            content = chunk.page_content.strip()
            if not content:
                continue
            section_path = _update_section_hierarchy(content, hierarchy) if suffix == ".pdf" else ""
            if section_path:
                chunk.metadata["section"] = section_path
                chunk.page_content = f"[Section: {section_path}]\n{content}"
            else:
                chunk.page_content = content
            enriched_chunks.append(chunk)

        processed_count += 1

    logger.info(
        "Split %d file(s) into %d total chunks.",
        processed_count,
        len(enriched_chunks),
    )
    return enriched_chunks


def get_or_build_vector_store(force_rebuild: bool = False) -> Chroma:
    """Loads existing ChromaDB if populated; otherwise embeds chunks in validated batches."""
    embeddings = OllamaEmbeddings(model=EMBEDDING_MODEL)
    vector_store = Chroma(
        persist_directory=str(CHROMA_PERSIST_DIR),
        embedding_function=embeddings,
        collection_name=COLLECTION_NAME,
    )

    existing_count = vector_store._collection.count()
    if existing_count > 0 and not force_rebuild:
        logger.info(
            "Loaded existing ChromaDB at '%s' (%d chunks). Skipping re-indexing.",
            CHROMA_PERSIST_DIR,
            existing_count,
        )
        return vector_store

    chunks = load_and_split_specs(SPECS_DIR)
    total_chunks = len(chunks)

    for i in range(0, total_chunks, BATCH_SIZE):
        batch = chunks[i : i + BATCH_SIZE]
        texts = [doc.page_content for doc in batch]
        embed_inputs = [f"search_document: {text}" for text in texts]
        metadatas = [doc.metadata for doc in batch]
        ids = [f"chunk_{idx}" for idx in range(i, i + len(batch))]

        vectors: list[list[float]] = []
        for attempt in range(1, 4):
            vectors = embeddings.embed_documents(embed_inputs)
            if vectors and len(vectors) == len(texts):
                break
            logger.warning(
                "Batch %d->%d returned %d/%d embeddings (attempt %d/3). Retrying...",
                i + 1,
                i + len(batch),
                len(vectors),
                len(texts),
                attempt,
            )
            time.sleep(5 * attempt)

        if not vectors or len(vectors) != len(texts):
            raise RuntimeError(
                f"Batch {i + 1}->{i + len(batch)} failed after 3 attempts "
                f"(got {len(vectors)} embeddings for {len(texts)} texts). "
                f"Pages: {metadatas[0].get('page')}..{metadatas[-1].get('page')}"
            )

        valid_ids, valid_texts, valid_metas, valid_vecs = [], [], [], []
        for doc_id, text, meta, vec in zip(ids, texts, metadatas, vectors):
            if vec:
                valid_ids.append(doc_id)
                valid_texts.append(text)
                valid_metas.append(meta)
                valid_vecs.append(vec)
            else:
                logger.warning(
                    "Skipping empty embedding for %s (Page %s, len=%d)",
                    doc_id,
                    meta.get("page"),
                    len(text),
                )

        if valid_vecs:
            vector_store._collection.upsert(
                ids=valid_ids,
                embeddings=valid_vecs,
                documents=valid_texts,
                metadatas=valid_metas,
            )

        logger.info(
            "Embedded batch %d -> %d / %d (saved %d)",
            i + 1,
            min(i + BATCH_SIZE, total_chunks),
            total_chunks,
            len(valid_vecs),
        )

    logger.info("ChromaDB persisted successfully at '%s'.", CHROMA_PERSIST_DIR)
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
        logger.info("  #%d | p.%s | %s -> %s...", idx, page_num, section, preview)

    llm = ChatGoogleGenerativeAI(
        model=LLM_MODEL,
        timeout=30,
        max_retries=2,
    )
    response = llm.invoke("Reply with 'Gemini API Connected' and nothing else.")
    logger.info("LLM Connectivity Check: %s", response.text)


def main() -> None:
    load_environment()
    vector_store = get_or_build_vector_store(force_rebuild=FORCE_REBUILD)
    verify_pipeline(vector_store)


if __name__ == "__main__":
    main()