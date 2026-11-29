<div align="center">

# Parivar Setu · परिवार सेतु

### *the family bridge*

**A voice-first, vernacular AI assistant that finds, explains and files Uttar Pradesh welfare schemes for the whole family — in the citizen's own dialect.**

[![Status](https://img.shields.io/badge/status-design%20complete%20%C2%B7%20build%20pending-orange)](docs/ROADMAP.md)
[![Hackathon](https://img.shields.io/badge/AI%20Kaushal%20Hackathon-2026-blue)](#)
[![Use Case](https://img.shields.io/badge/Use%20Case%202-Vernacular%20Citizen%20Services-green)](#)
[![Languages](https://img.shields.io/badge/languages-Hindi%20%C2%B7%20Awadhi%20%C2%B7%20Bhojpuri%20%C2%B7%20Urdu%20%C2%B7%20English-purple)](#)
[![License](https://img.shields.io/badge/license-MIT-lightgrey)](LICENSE)

[Landing page](index.html) · [Architecture](docs/ARCHITECTURE.md) · [Full design review (HTML)](docs/design-review.html) · [Pitch deck (PDF)](docs/assets/Parivar_Setu_Pitch.pdf) · [Roadmap](docs/ROADMAP.md)

</div>

---

> **Project status:** This repository currently holds the **complete system design, architecture and build plan** for Parivar Setu, prepared by **Team DawnStreak** for the **AI Kaushal Hackathon 2026**. Product code is written during the 24-hour hackathon window, following the plan in [`docs/ROADMAP.md`](docs/ROADMAP.md).

## The problem

Uttar Pradesh already holds the family data. Many eligible families still aren't enrolled.

| Metric | Value |
|---|---|
| Families linked through **Family ID** | ~4 crore |
| Welfare schemes linked to Family ID (across 32 departments) | 98 |
| Ultra-poor families identified under **Zero Poverty** (Aug 2025) | 13.32 lakh |
| Of those, covered by schemes (Jul 2026) | 4.25 lakh — **only 32%** |

Citizens don't know what they qualify for, can't parse eligibility fine print, and stall on forms written for Hindi/Urdu readers — while they speak Awadhi or Bhojpuri, and their documents are handwritten or scanned.

**The gap is the last mile: from _eligible_ to _filed_.** Discovery tools (e.g. myScheme) list schemes, but none of them know the family, explain it in the citizen's dialect, read her papers, and file the form.

## The solution, in one conversation

Meet **Sunita Devi** (a synthetic demo persona), 36, a widow from Barabanki with two daughters, who speaks Awadhi.

1. **She asks by voice, in Awadhi:** *"हमरे खातिर कौनो योजना है का?"* ("Is there any scheme for me?"). Key details are read back before anything is checked.
2. **Parivar Scan checks the whole family** — 4 members, every encoded scheme — straight from the Family ID record, with no questionnaire.
3. **No duplicates:** her mother-in-law already receives an old-age pension, so it isn't suggested again.
4. **Autofill from a phone photo:** her bank passbook is read (two independent reads must agree), and she confirms the account by typing the last 4 digits.
5. **Filed with the department:** she gets an application number and a **signed QR receipt** anyone can verify.

Result: **3 benefits** (widow pension ₹1,000/month + Kanya Sumangala for both daughters), with forms **23 of 27 fields pre-filled**.

## Key ideas

| | |
|---|---|
| 🗣️ **Voice-first, dialect-aware** | Hindi, Awadhi, Bhojpuri, Urdu and English via IndicConformer ASR + Indic Parler-TTS |
| 👨‍👩‍👧‍👦 **Parivar Scan** | Every family member checked against every scheme from one Family ID |
| ⚖️ **Code decides, never the model** | Eligibility comes only from an officer-approved, G.O.-cited **rule engine** (JSONLogic, tri-state, interval-aware) |
| 📚 **Cited RAG** | "How" and "where" questions answered only from cited G.O. clauses — or "I'm not sure" |
| 📄 **Document AI** | Handwritten/scanned passbooks and certificates read with VLM + TrOCR dual-read and validators |
| 📮 **Exactly-once filing** | Transactional outbox + idempotency keys + Ed25519-signed QR receipts |
| 🏛️ **Department view** | The same rules compiled to SQL over the whole registry: who is eligible but not enrolled |
| 🔌 **MCP server** | CM Helpline 1076 and CSC copilots get the same answers, with anonymous facts only |
| 🔒 **Privacy by design** | OTP consent, masked IDs, PII-free model prompts, hash-chained audit log, DPDP-aligned retention |
| 💸 **≈ ₹1 per filed application** | Open-weight models on State / IndiaAI GPUs, no per-call model fees |

## Architecture at a glance

```mermaid
flowchart TB
    subgraph Channels
        PWA[Citizen PWA<br/>voice · camera · chat]
        ADM[Admin console<br/>G.O. review & approval]
        OFF[Officer console]
        MCPC[MCP clients<br/>1076 · CSC copilots]
    end

    subgraph Gateway[FastAPI Gateway]
        GW[sessions · OTP consent · rate limits<br/>Idempotency-Key · PII-free logs]
        MCPS[MCP server<br/>anonymous facts only]
    end

    subgraph Graph[LangGraph — one run per turn]
        direction LR
        G1[guard_in] --> G2[understand] --> G3[parivar_scan] --> G4[explain / ask] --> G5[prepare_draft] --> G6[confirm_fields] --> G7[final_review] --> G8[submit]
    end

    subgraph Engines
        V[Voice<br/>IndicConformer · Parler-TTS]
        D[Document vision<br/>Gemma 4 · TrOCR]
        R[Rule engine<br/>JSONLogic · intervals]
        RAG[Hybrid RAG<br/>BM25 + e5 · RRF]
        MG[Model gateway<br/>local → Kaggle → API → replay]
        OB[Filing outbox<br/>Ed25519 receipts]
    end

    subgraph Stores
        DB[(Operational DB<br/>SQLite → Postgres)]
        KS[(Knowledge store)]
        BL[(Encrypted blobs)]
        AU[(Hash-chained audit log)]
    end

    PORTAL[[Department portal<br/>mock service]]
    REG[[Family ID registry<br/>mock]]

    PWA & ADM & OFF --> GW
    MCPC --> MCPS
    GW --> Graph
    Graph --> Engines
    Engines --> Stores
    OB --> PORTAL
    G3 --> REG
```

Read the full design in [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md).

## Tech stack (planned)

| Layer | Technology |
|---|---|
| Frontend | Progressive Web App (voice, camera, chat), SSE streaming |
| Backend | Python, **FastAPI**, **LangGraph**, FastMCP |
| Language model | **Gemma 4 E4B** (4-bit QAT, Ollama) → Gemma 4 26B / Sarvam-30B (Kaggle) → Groq / Gemini (fallback) |
| Speech | **IndicConformer 600M** (AI4Bharat) ASR · **Indic Parler-TTS** · Bhashini fallback |
| Documents | Gemma 4 vision + **TrOCR** second read · IFSC / Verhoeff validators |
| Retrieval | **bm25s** + **multilingual-e5-large-instruct** · Reciprocal Rank Fusion · mMiniLMv2 reranker |
| Rules | **JSONLogic** (tri-state, interval-valued) · compiled to SQL for **DuckDB** batch runs |
| Storage | **SQLite** (WAL) → PostgreSQL + pgvector · encrypted blob store · Valkey (production) |
| Security | OTP consent · AES-GCM at rest · **Ed25519** receipts · hash-chained audit log |
| Hardware target | One **RTX 4060 (8 GB VRAM)**, 32 GB RAM; State / IndiaAI GPUs in production |

## Documentation

| Document | What's inside |
|---|---|
| [Problem & Solution](docs/PROBLEM_AND_SOLUTION.md) | The gap, the Sunita persona, how we differ from existing tools |
| [Architecture](docs/ARCHITECTURE.md) | Five layers, LangGraph flow, the nine stations of a voice turn, latency budget |
| [AI Models](docs/AI_MODELS.md) | One open model per job, the four-tier fallback, the 8 GB VRAM budget |
| [RAG Pipeline](docs/RAG_PIPELINE.md) | Ingestion, clause chunking, embeddings, hybrid retrieval, confidence gate |
| [Rule Engine](docs/RULE_ENGINE.md) | Schemes as versioned, cited data; tri-state interval logic; rule lifecycle |
| [Document Pipeline](docs/DOCUMENT_PIPELINE.md) | Reading handwritten passbooks safely: quality gate, dual-read, validators |
| [Filing & Receipts](docs/FILING_AND_RECEIPTS.md) | Exactly-once filing via outbox + idempotency, signed QR receipts |
| [API Reference](docs/API_REFERENCE.md) | HTTP endpoints, SSE events, tool catalogue, MCP server |
| [Database](docs/DATABASE.md) | Six stores, full schema, retention policy |
| [Caching](docs/CACHING.md) | Versioned cache keys; what is and isn't cached |
| [Responsible AI](docs/RESPONSIBLE_AI.md) | Privacy, safety, prompt-injection defence, DPDP Act alignment |
| [Evaluation](docs/EVALUATION.md) | Test sets, bars and the public scorecard |
| [Cost & Scale](docs/COST_AND_SCALE.md) | How ≈ ₹1 per application is worked out; peak-load sizing |
| [Roadmap](docs/ROADMAP.md) | 24-hour build plan, MoSCoW scope, path to a district pilot |
| [Scheme Catalogue](docs/SCHEMES.md) | The 10 UP schemes encoded first, with eligibility and benefit |
| [Specs](docs/specs/) | Draft SQL schema, model config and an example scheme rule |

HTML pages (GitHub Pages ready, styled by [`style.css`](style.css)): [`index.html`](index.html) · [`architecture.html`](architecture.html) · [`roadmap.html`](roadmap.html) · [`design-review.html`](docs/design-review.html)

## Planned repository layout

```text
parivar-setu/
├── api/                  # FastAPI gateway, LangGraph flow, MCP server
│   ├── graph/            # nodes: guard_in, understand, parivar_scan, ...
│   ├── engines/          # rules, rag, voice, docs, filing, model gateway
│   └── platform/         # schema.sql, audit, cache, consent
├── web/                  # Citizen PWA + admin / officer consoles
├── portal_mock/          # Department portal mock (own DB, dedupes by key)
├── rules/<scheme>/       # Versioned, cited JSONLogic rules (git-diffable)
├── config/models.yaml    # Model tiers: local → kaggle → api → replay
├── evals/                # Personas, dialect clips, documents, RAG questions
├── tools/vram_check.py   # Measure the 8 GB budget on the test GPU
└── docs/                 # This design
```

## Team

**Team DawnStreak** — AI Kaushal Hackathon 2026, Use Case 2: *Vernacular Citizen Services Assistant*.

| Area | Owner |
|---|---|
| Backend, LangGraph flow, rule engine | A |
| AI pipelines (speech, documents, RAG) | B |
| Frontend (PWA, consoles) | C |
| Data, rules, demo and pitch | D |

> Sunita Devi and her family are a **synthetic persona**. All Family ID, portal, DigiLocker and e-District integrations are **mocked** and badged `SIMULATED`.

## License

Released under the [MIT License](LICENSE).
