# API Reference (planned)

[← Back to README](../README.md)

## 1. HTTP API

| Method and path | Purpose |
|---|---|
| `POST /session` | Create a guest session; sets the cookie |
| `POST /turn` | `{text}`, `{audio_id}` or `{doc_id}`, with an `Idempotency-Key` header |
| `POST /resume` | `{interrupt_id, payload}` for consent, OTP, confirmation or review |
| `POST /upload/audio`, `POST /upload/doc` | Returns `{id}`; encrypted at rest with a TTL |
| `GET /stream` | The session's SSE stream |
| `GET /verify/{token}` | Public receipt verification |
| `POST /admin/go`, `POST /admin/rules/{id}/approve` | Ingest and approve G.O.s |
| `GET /audit/verify` | Recompute the hash chain; returns the first broken row |
| `DELETE /session` | Erase the session and its data |

## 2. SSE events the phone renders

```text
event: token         {"text": "…"}
event: progress      {"stage": "ocr.rectify", "label_key": "reading_document"}
event: interrupt     {"interrupt_id": "…", "type": "ConfirmCard|ReviewForm|ConsentCard|OtpCard"}
event: ui            {"type": "SchemeList|DocRequest|Receipt|WhyPanel", "payload": {}}
event: status        {"draft_id": "…", "status": "QUEUED|SUBMITTED|ACKNOWLEDGED|REJECTED"}
event: notification  {"lock_screen_text_key": "generic_update", "scheme_id": "…"}
event: done          {}
```

Nodes emit **typed UI intents**, not HTML, so a WhatsApp or IVR adapter can later render the same intents without touching the graph.

## 3. Tool catalogue

Each tool is a plain function in the service layer, called by a **named graph node** — never by the model directly.

| Tool | Called by | Side effect | Sees personal data |
|---|---|---|---|
| `asr.transcribe(audio_id, lang)` | Turn handler | None | Audio, deleted after transcription |
| `text.normalise(text, lang)` | Turn handler | None | No |
| `guard.check(text)` | `guard_in` | None | No |
| `llm.understand(turn)` | `understand` | None | Pseudonymised summary only |
| `otp.send`, `otp.verify` | `load_family` | SMS (simulated) | Mobile number hash |
| `registry.get_family(family_id)` | `load_family`, after OTP | Read | Yes; masked before it enters state |
| `docs.extract(doc_id, doc_type)` | `ingest_doc` | None | Yes, encrypted at rest |
| `validate.ifsc`, `.verhoeff`, `.pin_district` | `ingest_doc` | None | In memory only |
| `names.match(a, b)` | `ingest_doc` | None | In memory only |
| `engine.evaluate(scheme_id, facts)` | `parivar_scan`, MCP | None | Facts only |
| `engine.next_question(results)` | `ask_missing` | None | No |
| `rag.search(query, scope)` | `rag_answer`, MCP | None | No |
| `forms.render_pdf(draft)` | `final_review` | Writes a PDF to the blob store | Yes |
| `filing.queue(draft)` | `submit` | Outbox row + draft status in one transaction | Yes, encrypted |
| `receipt.sign(application)` | Outbox worker | Ed25519 signature | Masked name |
| `tts.speak(text, lang)` | `respond` | Audio cache | No |
| `audit.append(event)` | Every side-effect node | Append-only row | Hashes only |

## 4. MCP server

The MCP server opens the eligibility rail to other agents — **CM Helpline 1076** agents, **CSC operator copilots** and other departments' bots — with **anonymous facts only**. They call the same engine and rule versions as the citizen app, so a helpline agent and a citizen get the same answer. **No personal data and no filing go over MCP.**

| Tool or resource | Takes | Returns |
|---|---|---|
| `search_schemes` | Free text and a language | Scheme ids, names and one-line summaries |
| `check_eligibility` | A scheme and anonymous facts: age, gender, income range, category, area | Verdict, missing facts and the proof trace with citations |
| `explain_scheme` | A scheme and a language | The reviewed explanation for the active version |
| `required_documents` | A scheme and anonymous facts | The conditional document list |
| `scheme://{id}` resource | A scheme id | The approved rule JSON and its `rule_hash` |
| *Not exposed* | — | Family ID lookup, drafts, filing, documents, audio |

### Controls

- **Transport:** Streamable HTTP at `/eligibility/mcp/`, FastMCP mounted inside the FastAPI app.
- **Auth:** bearer token per client (stored as a hash in `mcp_client`) in the hackathon; OAuth 2.1 per the MCP authorization spec in production.
- **Identifier rejection:** refuses 12-digit numbers that pass Verhoeff, 10-digit mobile numbers, Family ID formats, IFSC and account patterns, and name-like keys.
- **Limits and audit:** token bucket per client; every call writes an audit row with client id, tool, input hash and rule version.

### Sketch (`api/mcp_server.py`)

```python
from fastapi import FastAPI
from fastmcp import FastMCP     # pin the exact version in requirements.txt

mcp = FastMCP("parivar-setu-eligibility")

@mcp.tool
def check_eligibility(scheme_id: str, facts: dict) -> dict:
    """Cited verdict from ANONYMOUS facts (age, income range,
    category...). Rejects identifiers."""
    return engine.evaluate(scheme_id, reject_identifiers(facts)).as_dict()

@mcp.tool
def search_schemes(query: str, lang: str = "hi") -> list[dict]:
    """Schemes that match a need, with one-line summaries."""
    return rag.search_schemes(query, lang)

@mcp.tool
def explain_scheme(scheme_id: str, lang: str = "hi") -> dict:
    """The reviewed explanation for the active rule version."""
    return explanations.get(scheme_id, lang)

@mcp.tool
def required_documents(scheme_id: str, facts: dict) -> list[dict]:
    """Documents the applicant needs, from anonymous facts."""
    return engine.documents(scheme_id, reject_identifiers(facts))

@mcp.resource("scheme://{scheme_id}")
def scheme_rule(scheme_id: str) -> dict:
    """Approved rule JSON and rule_hash for the active version."""
    return rules.active(scheme_id).as_dict()

mcp_app = mcp.http_app(path="/mcp")
app = FastAPI(lifespan=mcp_app.lifespan)   # FastMCP's lifespan must reach FastAPI
app.mount("/eligibility", mcp_app)         # serves /eligibility/mcp/
```

## 5. Outside systems

| System | Used for | Hackathon | Production | Credentials |
|---|---|---|---|---|
| Family ID (Planning Dept, CeG) | Members, income, enrolments | Mock, badged `SIMULATED` | Family ID APIs | Issued by the State |
| DigiLocker, e-District | Verified certificates | Not used | Through API Setu | Partner keys + citizen consent |
| Department portals | Filing | Mock service with its own DB | Each department's API | `Idempotency-Key` on every call |
| Ollama | Tier-1 models | On the test PC | vLLM on State GPUs | Local only |
| Kaggle | Batch jobs (voice pre-rendering); optional tier 2 | Kaggle API | Not used | Server-side key only |
| Groq, Gemini, Bhashini | Tier-3 fallback | Hosted, synthetic data only | Jobs with no personal data | Server-side keys only |
