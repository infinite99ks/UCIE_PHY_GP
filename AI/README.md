# UCIe 3.0 Verification Agent

The agent reads a QuestaSim coverage report and the UVM files of a block, and suggests how to cover each empty bin: raise a `dist` weight, write a constraint, run a test, or check the testbench. Gemini makes the decision with rules from the UCIe 3.0 spec, and Python checks it.

It never changes your original files, and it does not run QuestaSim.

---

## 1. Setup (once)

You need Python 3.11 or newer and [Ollama](https://ollama.com). Run the commands in **PowerShell**, inside this `AI` folder.

```powershell
python -m pip install -r requirements.txt
ollama pull nomic-embed-text
Copy-Item .env.example .env
```

**Gemini key:** make your own key in [Google AI Studio](https://aistudio.google.com/apikey), then open `.env` and write it there:

```env
GOOGLE_API_KEY=your_key
```

Do not share or commit `.env`. Git ignores it.

**Spec files:** make a folder named `specs` and put these PDFs in it. They are not in Git, so take them from the team's Drive.

| File | Why |
| --- | --- |
| `full_spec_rev1.0.pdf` | The UCIe 3.0 spec (required) |
| `LTSM NOTES complete.pdf` | Says which LTSM features our RTL has (recommended) |

Then build the search database. Ollama must be running.

```powershell
python rag_setup.py
```

The first run is the long one. Later runs only read new or changed files.

---

## 2. Add the input files

Put everything directly in `inputs\tx`, without subfolders.

| File | Needed? |
| --- | --- |
| Coverage report (`.txt`) | Required |
| Sequence items and the shared package | Required |
| `tx_coverage_collector.svh` | Without it, the agent only guesses what a bin means |
| Sequences, virtual sequences, tests | Without them, it cannot name a test, and may suggest constraints that have no effect |
| `regression_batch.do` | Tells it which tests made the merged report |

The full TX testbench is on the `TX_Path` branch. To make the report, run this in `TX_PATH\sim`:

```powershell
vsim -c -do regression_batch.do
```

It writes `TX_PATH\covReport\merged_cov_report.txt`.

To copy all the files, change the first line to your own path:

```powershell
$tx = "C:\path\to\TX_PATH"
New-Item -ItemType Directory -Force inputs\tx
Copy-Item "$tx\covReport\merged_cov_report.txt" inputs\tx
Copy-Item "$tx\*Agent\*_seq_item.svh" inputs\tx
Copy-Item "$tx\LTSM Agent\ltsm_shared_pkg.sv" inputs\tx
Copy-Item "$tx\tx_coverage_collector.svh" inputs\tx
Copy-Item "$tx\*Agent\Sequences\*.svh" inputs\tx
Copy-Item "$tx\Virtual_Sequences\*.svh" inputs\tx
Copy-Item "$tx\Tests\*.svh" inputs\tx
Copy-Item "$tx\sim\regression_batch.do" inputs\tx
```

The report and the code must be from the same version. For a report of one test, put the test name in the file name, such as `normal_flow_test_cov_report.txt`.

---

## 3. Run

```powershell
python agent_graph.py
```

It takes a few minutes. If it stops, run it again and it continues. If you change an input file, it starts over and keeps the old results in a renamed folder.

---

## 4. Read the results

Results are in `outputs\tx\<report name>\`:

- **`ai_report.json`**: the decision and the reason for each bin.
- **`patched\*.svh`**: a copy of your file with the new weights. It appears only when a weight should change.
- **`ai_constraints_*.svh`**: new constraints. It appears only when one was needed.

| `status` | Meaning | What to do |
| --- | --- | --- |
| `CHECKED` | A change that passed the checks | Simulate it |
| `NEEDS_TEST` | A constraint cannot cover it | Run a test in `tests`. If the list is empty, try more seeds or add a sequence |
| `BLOCKED` | A cross bin that waits for the bins in `blocked_by` | Cover those first |
| `NEEDS_REVIEW` | A test sends the values already, or the order in the bin does not match the sequence | Check the sampling, the bin, or the sequence |
| `SKIPPED` | No useful change was found | Read `reasoning` |
| `FAILED` | No valid answer | Run again |

`decided_by` says who made the decision:

- `gemini`: accepted the first time.
- `gemini_corrected`: accepted after Python sent back the error.
- `rule`: Gemini was wrong 3 times or did not answer, so the fixed rules decided.

Start with `causes` in `ai_report.json`. Many bins are often empty for the same reason.

**To try a new weight:** compare the file in `patched` with yours, use it in the testbench, and run the regression with the **same seed** as before. Then you know that the weight made the difference.

---

## How it works

```text
Parser  ->  Generator (Gemini + spec search)  ->  Validator (Python)  ->  Resolver
                      ^                                |
                      +---- error, up to 3 attempts ---+
```

1. **Parser** reads the report and the SystemVerilog files.
2. **Generator** searches the spec and asks Gemini for a decision. Bins with the same cause share one question.
3. **Validator** checks the decision against the code and fixed rules.
4. **Resolver** merges new constraints on the same variable and writes the files.

Python computes the new weight: the old one x 2.

---

## Limits

- **`CHECKED` does not mean covered.** Only a simulation can show that.
- It reads the sequences as text and does not run them, so it can miss an order that a loop builds.
- It counts automatic cross bins (`<a,b>`) but does not decide them.
- **TX:** in one run with Gemini on a merged report with 25 empty bins, it made 11 decisions: 5 accepted the first time and 6 after a correction.
- **Check the names in `tests` yourself.** The agent can suggest a test that does not send the order the bin needs. In that run it did this for `mbinit_reversal_apply_to_pat_trans` and `active_to_phyretrain_trans`.
- A bin with "Same cause as ..." has the reason of the other bin, so some details may not fit it.
- **Sideband:** it has not been tried on a real Sideband report yet. When you have one, use the same steps with `inputs\sideband`.
- Parts of your code and of the spec are sent to Gemini.

---

## Problems

| Message | Fix |
| --- | --- |
| `GOOGLE_API_KEY is missing` | Add the key to `.env` |
| `The spec database ... was not found` | Run `rag_setup.py` |
| `Ollama is not ready` or `The spec database cannot be searched` | Start Ollama, then run `ollama pull nomic-embed-text` |
| `Skipping ...: it has no coverage .txt report` | Put the report in the same folder as the `.svh` files |
| `got no answer from Gemini because of a service error` | Wait a little, then run again. Only those bins are asked again |
