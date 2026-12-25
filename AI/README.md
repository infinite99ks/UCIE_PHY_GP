# UCIe 3.0 Verification Agent

An autonomous AI-driven constraint generation framework for accelerating functional coverage closure in **UCIe 3.0 Logical PHY** UVM verification. Powered by **LangGraph**, **ChromaDB**, local **Ollama** embeddings, and **Google Gemini**, the agent parses SystemVerilog sequence items and coverage reports, retrieves relevant protocol rules from the official UCIe 3.0 specification, and generates validated SystemVerilog constraints for every uncovered coverage bin.

---

## Key Features

* **Hybrid RAG Architecture (Local Retrieval + Cloud Reasoning):** Uses local `nomic-embed-text` embeddings via Ollama to index and query the 587-page UCIe 3.0 specification (1,977 chunks) with zero embedding API costs or rate-limit bottlenecks, while leveraging `gemini-3.5-flash-lite` with Pydantic structured outputs for constraint synthesis.
* **Multi-Block Execution:** Automatically discovers and processes independent hardware blocks (`inputs/tx/`, `inputs/sideband/`, etc.) and isolates outputs per block to prevent variable collisions across different `uvm_sequence_item` classes.
* **Multi-File & Multi-Bin Coverage Loop:** Aggregates `rand`/`randc` variables and `enum` literals across multiple `.sv` files per block and iterates through all uncovered (`0 hits`) bins sequentially.
* **Self-Correcting Validation Loop:** Checks generated constraints for SystemVerilog syntax, balanced braces, and undeclared/hallucinated identifiers against parsed `rand` variables and `enum` constants, automatically feeding validation errors back to the LLM for up to 3 retries per bin.
* **Spec Traceability:** Includes exact UCIe 3.0 specification page citations alongside every generated constraint in a structured JSON audit report.

---

## Architecture

```text
                        ┌────────────────────────────────────┐
                        │   UCIe 3.0 Spec PDF (587 pages)    │
                        └─────────────────┬──────────────────┘
                                          │ rag_setup.py (pypdf + Ollama)
                                          ▼
                        ┌────────────────────────────────────┐
                        │  ChromaDB (ucie_spec_rules, local) │
                        └─────────────────┬──────────────────┘
                                          │ Top-K Retrieval (k=4)
                                          ▼
START ──► [Node 1: Parser] ──► [Node 2: RAG & Generator] ──► [Node 3: Validator & Saver]
          (SV + Coverage)       (Ollama + Gemini 3.5)         (Syntax & Symbol Checks)
                                          ▲                             │
                                          │   (retry / next_bin)        │
                                          └─────────────────────────────┤
                                                                        │ (all bins done)
                                                                        ▼
                                                                       END
```

| Component | Technology | Role |
| :--- | :--- | :--- |
| **Workflow Orchestration** | LangGraph (`StateGraph`) | Cyclic 3-node state machine with retry & multi-bin routing |
| **LLM** | Google Gemini (`gemini-3.5-flash-lite`) | SystemVerilog constraint synthesis with Pydantic structured output |
| **Embeddings** | Ollama (`nomic-embed-text`) | Local 768-dim embeddings (8192-token context, zero quota limits) |
| **Vector Store** | ChromaDB (`langchain-chroma`) | Persistent local vector database (`./ucie_chroma_db`) |
| **PDF Ingestion** | `pypdf` + `RecursiveCharacterTextSplitter` | Spec text extraction with page-level metadata preservation |

---

## Project Structure

```text
UCIe_Verification_Agent/
├── inputs/
│   ├── sideband/
│   │   ├── ucie_sb_seq_item.sv      # Sideband UVM sequence item(s)
│   │   └── coverage_report.txt      # Sideband functional coverage report
│   └── tx/
│       ├── ucie_tx_seq_item.sv      # TX path UVM sequence item(s)
│       └── coverage_report.txt      # TX path functional coverage report
├── outputs/
│   ├── sideband/
│   │   ├── ai_constraints.svh       # Validated SV constraints for Sideband
│   │   └── ai_report.json           # Generation audit log & spec citations
│   └── tx/
│       ├── ai_constraints.svh       # Validated SV constraints for TX
│       └── ai_report.json           # Generation audit log & spec citations
├── specs/
│   └── full_spec_rev1.0.pdf         # UCIe 3.0 Specification (not tracked in Git)
├── ucie_chroma_db/                  # Local ChromaDB persistence (auto-generated)
├── rag_setup.py                     # Offline spec ingestion & RAG smoke test
├── agent_graph.py                   # Multi-block, multi-bin LangGraph agent
├── requirements.txt                 # Python dependencies
├── .env                             # Environment variables (GOOGLE_API_KEY)
└── .gitignore
```

---

## Prerequisites

* **Python 3.11+** (Conda or virtual environment recommended)
* **Ollama** installed and running locally ([ollama.com](https://ollama.com))
* **Google AI Studio API Key** for Gemini

---

## Quick Start

1. **Install Python dependencies:**
   ```bash
   pip install -r requirements.txt
   ```

2. **Pull the local embedding model via Ollama:**
   ```bash
   ollama pull nomic-embed-text
   ```

3. **Configure your API key:**
   Create a `.env` file in the project root:
   ```env
   GOOGLE_API_KEY=your_google_api_key_here
   ```

4. **Place the UCIe 3.0 Specification PDF:**
   Put the specification PDF at `specs/full_spec_rev1.0.pdf`.

5. **Build the local vector store (run once):**
   Ensure the Ollama service is running, then index the specification into ChromaDB:
   ```bash
   python rag_setup.py
   ```

6. **Run the Multi-Block Verification Agent:**
   Place each block's `.sv` file(s) and `.txt` coverage report inside `inputs/<block_name>/` (e.g., `inputs/tx/`, `inputs/sideband/`), then run:
   ```bash
   python agent_graph.py
   ```

---

## Outputs

For every block folder under `inputs/`, the pipeline generates two artifacts in `outputs/<block_name>/`:

* **`ai_constraints.svh`**: Ready-to-include SystemVerilog constraint blocks for all passing bins.
* **`ai_report.json`**: Detailed verification report containing block pass/fail counts, attempt history, generated code, technical reasoning with UCIe 3.0 page numbers, and any validation errors for failed bins.

---

## Roadmap

* Adapt `parser_node` regex patterns to native QuestaSim/VCS coverage report formats.
* Upgrade PDF ingestion to preserve multi-column tables and bit-field diagrams (e.g., Markdown table extraction + cross-encoder reranking).
* Integrate a closed-loop UVM simulation runner to verify compilation and measure real functional coverage gain automatically.