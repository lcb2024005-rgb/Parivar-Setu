# RAG Pipeline

[← Back to README](../README.md)

**RAG answers "how" and "where" from cited clauses; it never decides eligibility.**

- *"Where do I get an income certificate?"* → **RAG**
- *"Am I eligible?"* → **Rule engine**

The corpus is small (≈ 3,000 chunks for 10 schemes, estimated), so the whole index lives in memory and is rebuilt per scheme on every approval.

## 1. What goes in

| Source | Example | Becomes | For 10 schemes |
|---|---|---|---|
| G.O.s and notifications | Kanya Sumangala G.O.; 2026-27 pre-matric notification | Clause chunks with paragraph citations | ≈ 40 PDFs |
| Portal FAQs and help pages | `sspy-up.gov.in`, `scholarship.up.gov.in` FAQs | One chunk per Q&A | ≈ 15 pages |
| Procedure guides (team-written, reviewed) | Income certificate on e-District; DBT seeding; Aadhaar update | One chunk per task, citing the official page | ≈ 20 guides |
| Reviewed FAQ answers | "Where do I apply for widow pension?" | Served word for word, matched before any generation | ≈ 20 per scheme |
| Office and CSC directory | Block offices and CSCs by district | SQL rows filtered by district; not embedded | 1 table |

## 2. Ingestion

```mermaid
flowchart LR
    S[Source<br/>G.O. PDF · FAQ · guide] --> F[Fingerprint<br/>sha256, stored once]
    F --> FC{Font check<br/>Kruti Dev / legacy?}
    FC -- legacy --> LF[Convert to Unicode<br/>or rasterise + VLM]
    LF --> ST
    FC -- Unicode --> ST[Structure<br/>paras 1., क, ii, tables]
    ST --> CH[Chunk<br/>one clause + header]
    CH --> EM[Embed<br/>e5 on CPU, cached by sha256]
    EM --> IX[Index<br/>bm25s + vectors, new version, swap]
```

On approval, only **changed clauses** re-run the last three steps.

## 3. Chunking — the clause is the unit, because the clause is the citation

| Source | Unit | Size | Rule |
|---|---|---|---|
| G.O. clause | One numbered para or sub-para | 120–380 tokens | Never cross a para number. Split a long clause at `।` or `;` and repeat one sentence. Merge short sibling sub-clauses under their parent. |
| G.O. table | A group of rows | ≤ 380 tokens | Repeat column headers in every chunk, so "₹46,080 (rural)" keeps its meaning. |
| FAQ | One Q with its answer | ≤ 380 tokens | The question stays in the text, so a citizen's question matches it directly. |
| Procedure | One task's steps | ≤ 380 tokens | Steps keep their numbers; one step of overlap when split. |

Tokens are counted with e5's own tokenizer (XLM-RoBERTa). The model reads at most 512 tokens including header; 380 leaves room. Generic splitters cut clauses in half, which breaks citations.

Each chunk gets a **context header** before embedding: scheme name (Hindi + English), section, G.O. number, paragraph and effective date. Citizens never see the header.

```json
{
  "chunk_id": "sha256:9f2c…",
  "kind": "clause",
  "scheme_id": "ksy",
  "version": "2026-12-08.1",
  "source": {"sha256": "…", "go": "<G.O. no.>", "para": "4(ii)", "page": 2},
  "header": "योजना: मुख्यमंत्री कन्या सुमंगला योजना (Kanya Sumangala) | भाग: पात्रता | G.O. <G.O. no.> अनुच्छेद 4(ii) | लागू: 1 अप्रैल 2024 से",
  "text": "लाभार्थी के परिवार की वार्षिक आय अधिकतम ₹3 लाख हो।",
  "tokens": 61,
  "lang": "hi"
}
```

## 4. Embedding strategy

- **One model everywhere:** `multilingual-e5-large-instruct`, 1024 dimensions. Query and passage vectors must come from the same model, so it has no Kaggle/API fallback; it runs on CPU in every tier.
- **Asymmetric prompts:** passages embedded as header + text, no instruction. Queries get `Instruct: Given a citizen's question about a UP welfare scheme, retrieve the passage that answers it\nQuery: …`
- **Exact search:** L2-normalised float32, so cosine = dot product. 3,000 × 1024 × 4 bytes ≈ 12 MB, searched in milliseconds with numpy. No vector DB until ~100,000 chunks.
- **Cached by content:** each vector keyed by `sha256(model, header, text)` — a rule change re-embeds only changed clauses.

## 5. Retrieval — two lanes, one fusion, a gate, then a checked answer

```mermaid
flowchart LR
    Q[Standalone query<br/>Hindi + English] --> FAQ{Reviewed FAQ?<br/>cosine ≥ 0.92, same scheme}
    FAQ -- yes --> SERVE[Serve as is<br/>reviewed, no LLM]
    FAQ -- no --> B[BM25 bm25s<br/>Hindi tokens + glossary<br/>top 30]
    FAQ -- no --> D[Dense e5 1024-d<br/>top 30]
    B --> RRF[Fuse RRF<br/>k = 60, top 20]
    D --> RRF
    RRF --> RR[Rerank optional<br/>cross-encoder, top 5]
    RR --> G{Confidence gate<br/>score ≥ τ, scheme in scope}
    G -- no --> NO[Say so plainly<br/>1076 helpline + portal]
    G -- yes --> GEN[Generate<br/>LLM reads 5 chunks, cites every sentence]
    GEN --> CV[Claim validator<br/>cites exist; numbers appear in chunk]
    CV --> ANS[Answer ≤ 120 words<br/>with G.O. para chips]
```

Both lanes filter to: **this scheme, the active version, in force today**.

| Step | Setting | Why |
|---|---|---|
| Query | Understand writes `query_hi` and `query_en`, resolving "उसके लिए" to the scheme in focus | Spoken follow-ups rarely name the scheme |
| Glossary | ≈ 300 dialect/synonym pairs (बिटिया → बेटी, पिंसिन → पेंशन, आमदनी ↔ आय) added to BM25 query | BM25 matches words, not meaning |
| BM25 | bm25s; NFC + nukta folding; Devanagari-aware tokens; top 30 | Exact terms: scheme names, documents, amounts |
| Dense | e5 vectors for both queries; higher score counts; top 30 | Paraphrase and dialect |
| Filters | Scheme scope; active version; in force today; chunk kind | No answer from a superseded G.O. |
| Fusion | Reciprocal rank fusion, k = 60, top 20 | No score calibration needed between lanes |
| Rerank | `cross-encoder/mmarco-mMiniLMv2-L12-H384-v1`, top 5; kept only if it raises recall@5 | Small, multilingual, includes Hindi |
| Gate | Abstain if best score < τ or no chunk from scoped scheme; τ tuned on eval set | "I don't know" beats a wrong office address |
| Generate | 5 chunks, ≤ 1,800 tokens; JSON `{sentences: [{text, cites}]}`; ≤ 120 words | Every sentence points at a chunk |
| Validate | Each sentence cites a given chunk; every number/₹/date appears in a cited chunk; scheme names in catalogue | The model cannot add a fact |
| Evaluate | 60 procedural questions with gold clauses (20 hi, 15 awa, 15 bho, 10 en) + 10 unanswerable | Recall@5, citation precision, correct abstentions |

Sentences that fail the claim validator are dropped; if none remain, the assistant says it doesn't know and gives the helpline and portal link.
