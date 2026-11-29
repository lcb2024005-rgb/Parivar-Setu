# Architecture

[← Back to README](../README.md) · Interactive version: [`architecture.html`](../architecture.html) · Original long-form review: [`design-review.html`](design-review.html)

A **FastAPI** service runs a **LangGraph** flow. Language models hear, read and phrase. **Only the rule engine decides eligibility.** The citizen confirms every risky field. The outbox files exactly once.

## 1. Five layers

```mermaid
flowchart TB
    subgraph L1[1 · Channels — who talks to it]
        PWA[Citizen PWA<br/>voice · camera · chat]
        ADM[Admin console<br/>G.O. review, approval]
        OFF[Officer console<br/>mock department]
        MCPC[MCP clients<br/>1076 · CSC copilots]
        WA[WhatsApp · IVR<br/><i>later, same graph</i>]
    end

    subgraph L2[2 · Gateway — one FastAPI app]
        GW[session · OTP consent · rate limits & token budgets<br/>Idempotency-Key · PII-free logs]
        MCPS[MCP server — anonymous facts only]
    end

    subgraph L3[3 · LangGraph — one run per turn]
        GRAPH[run_turn]
    end

    subgraph L4[4 · Engines — called by nodes]
        VOICE[Voice<br/>IndicConformer ASR on CPU<br/>clips + Parler-TTS]
        DOCV[Document vision<br/>quality gate · rectify · QR first<br/>VLM JSON · validators · dual-read]
        RULE[Rule engine<br/>tri-state JSONLogic, intervals<br/>proof trace · SQL compiler]
        RAG[Hybrid RAG<br/>clause chunks · BM25 + e5 · RRF<br/>rerank · gate · cited answers]
        MGW[Model gateway<br/>local → Kaggle → API → replay<br/>health check 800 ms · budgets]
        OUT[Filing outbox<br/>one transaction · retry + breaker<br/>Ed25519 QR receipt]
    end

    subgraph L5[5 · Stores — SQLite → Postgres]
        OPDB[(Operational DB<br/>facts · drafts · outbox · consent)]
        KDB[(Knowledge store<br/>scheme versions · chunks · vectors)]
        BLOB[(Blob store, encrypted<br/>documents · audio · PDFs · G.O.s)]
        CACHE[(Cache<br/>kv table → Valkey)]
        ANA[(Analytics · DuckDB<br/>district view · impact preview)]
        AUD[(Audit log<br/>append-only, hash-chained)]
    end

    subgraph SIDE[Model hosts & partner systems]
        T1[1 · Our GPU RTX 4060<br/>Ollama · Gemma 4 E4B]
        T2[2 · Kaggle optional<br/>Gemma 4 26B / Sarvam-30B]
        T3[3 · Hosted APIs<br/>Groq · Gemini · Bhashini]
        T4[4 · Replay<br/>recorded responses]
        PORTAL[[Department portal mock<br/>own service, dedupes by key]]
        REG[[Family ID registry mock<br/>Planning Dept API later]]
        DL[[DigiLocker · e-District<br/>via API Setu, production]]
    end

    PWA -- "POST /turn · SSE" --> GW
    ADM -- "POST /admin/go" --> GW
    OFF --> GW
    MCPC -- "MCP over HTTP" --> MCPS
    GW --> GRAPH
    MCPS --> RULE
    MCPS --> RAG
    GRAPH --> VOICE & DOCV & RULE & RAG & OUT
    VOICE & DOCV & RAG --> MGW
    MGW --> T1 -.-> T2 -.-> T3 -.-> T4
    OUT --> PORTAL
    GRAPH --> REG
    L4 --> L5
```

The department portal is a **separate service with its own database**, so "filed" means a write crossed a service boundary.

### Three design rules

| Rule | Meaning |
|---|---|
| **Perceive, decide, confirm** | LLMs hear, read and phrase. The rule engine decides, from approved rules with citations. The citizen confirms every risky field. The outbox files exactly once. |
| **The graph calls tools, not the model** | No free tool-calling on the citizen path. The model returns JSON that code validates; only graph nodes run tools. Text hidden in a document **cannot trigger a filing**. |
| **One interface, four drivers** | Every model sits behind one interface with `local`, `kaggle`, `api` and `replay` drivers, set in `config/models.yaml`. Swapping a model is a config line. |

## 2. The LangGraph flow

```mermaid
stateDiagram-v2
    [*] --> guard_in
    guard_in --> respond: distress / scam / injection<br/>(reviewed template, no LLM)
    guard_in --> understand
    understand --> rag_answer: intent = question
    understand --> parivar_scan: intent = discover / apply
    rag_answer --> respond
    parivar_scan --> explain_ask: NEEDS_INFO → next question
    parivar_scan --> prepare_draft: citizen chose a scheme
    explain_ask --> respond
    prepare_draft --> confirm_fields
    confirm_fields --> final_review: ⏸ interrupt — waits for a tap
    final_review --> submit: ⏸ interrupt — citizen approves
    submit --> respond: application no. + QR receipt
    respond --> [*]: back to the phone
```

- `confirm_fields` and `final_review` are **LangGraph interrupts** — the run pauses and resumes via `POST /resume`.
- Side-effect nodes take **idempotency keys only from state**, so a LangGraph replay cannot file twice.
- Nodes emit **typed UI intents** (not HTML), so a WhatsApp or IVR adapter can later render the same intents without touching the graph.

## 3. One voice turn: nine stations

AI models work at four of them: hearing, understanding, composing and speaking. The turn handler transcribes and normalises **before** the graph runs, so the graph only ever sees text.

| # | Station | Component | Kind | Budget |
|---|---|---|---|---|
| 1 | Speak | PWA microphone, Opus or MP4 | device / network | ≈ 0.3 s |
| 2 | Transcribe | IndicConformer, CPU, ONNX | speech model | ≈ 0.6 s |
| 3 | Normalise | numbers, dialect glossary, NFC | deterministic | < 0.05 s |
| 4 | Guard | rules + screen: distress, scams, injection | deterministic | < 0.05 s |
| 5 | Understand | Gemma 4 E4B, **one JSON call** | language model | ≈ 1.0 s |
| 6 | Decide | rule engine — **no LLM here** | deterministic | < 0.01 s |
| 7 | Compose | reviewed templates; LLM writes glue only | language model | ≈ 0.5 s |
| 8 | Check | claim validator: names, ₹, dates | deterministic | < 0.01 s |
| 9 | Speak back | pre-rendered clips + Parler-TTS, streamed | speech model | ≈ 0.4 s |
| | **Turn, voice to voice** | | | **≈ 2.9 s** (target p50 ≤ 3.5 s) |

> These are estimates. `tools/vram_check.py` and the venue rehearsal replace them with measured p50 and p90.

### What the model sees on every call

A byte-identical, cached **shared prefix** of ≈ 3,000 tokens, so Ollama only processes new tokens:

| Block | Tokens | Contents |
|---|---|---|
| System rules | ≈ 600 | Role, "never state a verdict", output rules, safety |
| JSON schemas | ≈ 400 | Understand, compose, RAG answer and document schemas |
| Scheme catalogue | ≈ 1,400 | Scheme ids, names and aliases in 5 languages; the fact paths each rule reads |
| Dialect glossary | ≈ 600 | Awadhi and Bhojpuri words mapped to Hindi; number words |
| Session summary | ≈ 300 | Members as `m1`–`m5` with relation, age band, gender; known facts and source; pending question |
| Last four turns | ≈ 500 | Recent messages, trimmed |
| Task and utterance | ≈ 200 | Which job this call does, then the normalised text |

**The model never sees names, Aadhaar numbers, account numbers or the Family ID.** Members are `m1`…`m5`; templates put names back after generation.

### Worked example — turn 1

1. **Speak:** *हमार मनई दुई साल पहिले गुजर गए। दुई बिटिया हैं। हमरे खातिर कौनो योजना है का?*
2. **Transcribe:** IndicConformer returns Devanagari text + confidence. Below threshold → ask to repeat.
3. **Normalise:** `दुई → 2`, `डेढ़ लाख → 1,50,000`; glossary maps `हमार मनई → मेरे पति`; Unicode NFC.
4. **Guard:** distress, abuse, "pay a fee to apply" scams, injected instructions. A hit → reviewed helpline template, no model call.
5. **Understand:**

```json
{
  "intent": "discover",
  "lang": "awa",
  "facts": [
    {"path": "m1.marital_status", "value": "widowed",
     "span": "हमार मनई दुई साल पहिले गुजर गए", "conf": 0.9},
    {"path": "family.daughters_count", "value": 2,
     "span": "दुई बिटिया", "conf": 0.95}
  ],
  "scheme_hint": null,
  "query_hi": null
}
```

6. **Decide:** `parivar_scan` evaluates every member × scheme. Widow pension for `m1` is `NEEDS_INFO` (income missing). Asking about income resolves the most open pairs → next question.
7. **Compose:** question from a reviewed Awadhi template; model writes at most one connecting sentence.
8. **Check:** claim validator checks every scheme name, ₹ amount and date against this turn's engine result. Anything unsupported → template-only text.
9. **Speak back:** fixed phrases, numbers and names play as pre-rendered clips; new text → Parler-TTS, then Bhashini.

### Turn 2 — interval reasoning

*"साल भर मा डेढ़ लाख के आसपास।"* → the normaliser reads "about ₹1.5 lakh" as the interval **₹1,35,000–1,65,000**. Income is a tier-2 field, so it is read back before use.

```json
{
  "member_id": "m1", "scheme_id": "widow_pension",
  "rule_version": "2026-12-08.1", "verdict": "ELIGIBLE",
  "trace": [
    {"clause": "widowed", "fact": "stated", "result": true},
    {"clause": "age_18", "fact": "registry: 36", "result": true},
    {"clause": "income", "fact": "[135000, 165000]",
     "rule": "<= 200000", "result": true,
     "cite": {"go": "<G.O. no.>", "para": "<para>"}}
  ]
}
```

The whole interval is under the ₹2,00,000 limit, so the verdict holds **without an exact figure**.

## 4. Engines

| Engine | Responsibility | Detail doc |
|---|---|---|
| Voice | ASR (IndicConformer), normalisation, TTS (clips + Parler) | [AI_MODELS.md](AI_MODELS.md) |
| Document vision | Quality gate, rectify, QR-first, VLM JSON, dual-read, validators | [DOCUMENT_PIPELINE.md](DOCUMENT_PIPELINE.md) |
| Rule engine | Tri-state JSONLogic over intervals, proof trace, next-question, SQL compiler | [RULE_ENGINE.md](RULE_ENGINE.md) |
| Hybrid RAG | Clause chunks, BM25 + e5, RRF, rerank, gate, cited answers | [RAG_PIPELINE.md](RAG_PIPELINE.md) |
| Model gateway | Tiered drivers, health checks, token budgets, replay | [AI_MODELS.md](AI_MODELS.md) |
| Filing outbox | Transactional outbox, retries, circuit breaker, signed receipts | [FILING_AND_RECEIPTS.md](FILING_AND_RECEIPTS.md) |

## 5. Stores

See [DATABASE.md](DATABASE.md) for the full schema and retention rules, and [CACHING.md](CACHING.md) for cache keys.

## 6. Department view

The rules that answer Sunita **compile to SQL** and run over the whole registry in DuckDB. A department sees, by district and gram panchayat, the families who are **eligible but not enrolled**, ranked by benefit value — the outreach list the Zero Poverty campaign needs. Before a new G.O. is approved, the same view previews its impact (e.g. *"Draft G.O. preview: 1,284 more families eligible"*). Drill-down to individual families is role-gated and logged.

## 7. Hackathon → production

| Concern | Hackathon (24 h) | Production |
|---|---|---|
| Models | Our GPU → optional Kaggle → hosted APIs (synthetic data only) | Open models on State Data Centre / IndiaAI GPUs |
| System of record | SQLite in WAL mode | PostgreSQL with RLS and PITR |
| Retrieval index | In memory: bm25s + numpy | Qdrant hybrid, or pgvector + OpenSearch BM25 |
| Cache & rate limits | SQLite kv + in-process dict, one worker | Valkey, many stateless workers |
| Events & SSE fan-out | In-process broker | Valkey Streams or pub/sub |
| Checkpoints | AsyncSqliteSaver, AES-encrypted | AsyncPostgresSaver, AES-encrypted |
| Documents | Encrypted local files with TTL | Object storage with KMS envelope encryption |
| Registry, identity, documents | Mocks badged `SIMULATED` | Family ID APIs; DigiLocker & e-District via API Setu |
| MCP auth | Bearer token per client | OAuth 2.1, per-client scopes and limits |
| Observability | Structured logs + audit table | OpenTelemetry, Langfuse self-hosted in India |
