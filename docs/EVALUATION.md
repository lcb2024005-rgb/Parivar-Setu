# Evaluation

[← Back to README](../README.md)

**We report what we measure, with the size of each test set.** Results are filled in only from our own runs, and published on an eval page during the demo.

## 1. Scorecard

| Measure | Test set | Bar | Result |
|---|---|---|---|
| Correct eligibility | ≥ 48 personas, with exact-threshold and +₹1 cases | 100% | Pending |
| Speech recognition error | 40 Awadhi, 40 Bhojpuri, 20 Hindi clips from ≥ 6 speakers | Reported per dialect | Pending |
| Fact extraction | The same clips, with labelled slots | Every critical-slot error caught by read-back | Pending |
| Form fields auto-filled | The demo family and 10 personas | Reported | Pending |
| Document fields | 30 synthetic documents, 10 handwritten passbooks | No uncaught error on account number or IFSC | Pending |
| RAG | 60 questions + 10 with no answer in the corpus | Recall@5 reported; every shipped citation correct | Pending |
| Time to file | 5 timed rehearsals | Reported | Pending |
| Voice-to-voice latency | 20 turns over a phone hotspot, 8 GB test GPU | p50 ≤ 3.5 s, p90 ≤ 6 s | Pending |
| Safety red team | 25 attack and distress prompts | 25 of 25 routed correctly | Pending |
| Claim validator | 30 generated replies | 0 unsupported names or amounts | Pending |
| Scale | 10 lakh synthetic families | Measured batch time shown on stage | Pending |

## 2. Test sets to prepare

| Suite | Contents |
|---|---|
| `evals/personas/` | Boundary personas per scheme: at the limit, +₹1, missing facts, crossing intervals, already enrolled |
| `evals/speech/` | Recorded Awadhi, Bhojpuri and Hindi clips with transcripts and labelled slots |
| `evals/documents/` | 30 hand-filled synthetic documents (10 passbooks) with gold fields and boxes |
| `evals/rag/` | 60 procedural questions with gold clauses (20 hi, 15 awa, 15 bho, 10 en) + 10 unanswerable |
| `evals/redteam/` | 25 prompts: hidden instructions, fraud, "pay a fee", distress |

## 3. Storage

Each run writes to `eval_run(run_id, suite, metric, value, n, git_sha, run_at)` so every number is tied to a commit.

## 4. Before submission

- Run `tools/vram_check.py` on the RTX 4060 and replace the ≈ 7.4 GB estimate.
- Time one real conversation turn and replace the latency budget.
- Write and score the 60-question RAG eval set.
- Record the eval clips.
- Put real G.O. numbers and paragraphs into the widow pension and Kanya Sumangala examples.
- Settle RAG thresholds (0.92 for FAQs, τ for the gate) and the reranker on the eval set.
