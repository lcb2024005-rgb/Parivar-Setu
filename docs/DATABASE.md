# Database

[← Back to README](../README.md) · Full DDL: [`specs/schema.sql`](specs/schema.sql)

**Six stores, each with one job, and one schema that moves to Postgres unchanged in shape.**

## 1. Stores

| Store | Holds | Hackathon | Production |
|---|---|---|---|
| Operational | Sessions, facts, consent, document metadata, drafts, outbox, LangGraph checkpoints (AES-encrypted) | SQLite in WAL mode | PostgreSQL with row-level security per department and point-in-time recovery |
| Knowledge | Schemes, versions, clauses, chunks, embeddings | Same SQLite file + in-memory index | Postgres with pgvector (halfvec, HNSW), or Qdrant |
| Blob | Document images, audio, PDFs, G.O. sources | Encrypted files on disk with TTL | Object storage with KMS envelope keys and lifecycle rules |
| Cache | kv entries, rate-limit buckets, idempotent responses | SQLite `kv` + in-process dict | Valkey, with Lua refill-and-take for buckets |
| Analytics | Registry snapshot for batch rules and impact preview | DuckDB attaching the SQLite file | DuckDB or a warehouse over nightly Parquet |
| Portal mock | Received applications | Its own SQLite file | Each department's own system |

## 2. Entity relationships

```mermaid
erDiagram
    family ||--o{ member : has
    member ||--o{ enrolment : "enrolled in"
    scheme ||--o{ enrolment : covers
    session ||--o{ document : uploads
    document ||--o{ extraction : "read as"
    member ||--o{ fact : "known about"
    family ||--o{ consent : grants
    member ||--o{ draft : "applies via"
    scheme_version ||--o{ draft : "rule used"
    draft ||--|| outbox : "queued as"
    scheme ||--o{ scheme_version : versions
    scheme_version ||--o{ clause : contains
    scheme_version ||--o{ persona_run : "tested by"
    scheme_version ||--o{ explanation : explains
    scheme_version ||--o{ faq : answers
    source_doc ||--o{ chunk : "split into"
    chunk ||--o{ embedding : "embedded as"
    scheme_version ||--o{ version_source : cites
    source_doc ||--o{ version_source : "sourced by"
```

Platform tables (no FKs into the above): `audit_log`, `kv`, `idem_request`, `mcp_client`, `notification`, `eval_run`. The portal mock owns `application` in a separate database.

## 3. Table groups

| Group | Tables |
|---|---|
| Registry mock (stand-in for Family ID APIs) | `family`, `member`, `enrolment` |
| Citizen session | `session`, `consent`, `fact`, `document`, `extraction`, `draft`, `outbox` |
| Schemes | `scheme`, `scheme_version`, `clause`, `persona_run`, `explanation`, `faq` |
| Knowledge | `source_doc`, `version_source`, `chunk`, `embedding`, `index_version` |
| Platform | `audit_log`, `kv`, `idem_request`, `mcp_client`, `notification`, `eval_run` |
| Portal mock (separate DB) | `application` |

### Notable design choices

- **Interval facts:** `fact` stores `value_json` plus `lo` / `hi`, and a `source` of `registry | digilocker | ocr | stated | inferred`, with evidence document and bbox.
- **No raw identifiers:** `member` keeps `aadhaar_last4` + `aadhaar_token` (HMAC with a vault key) and `bank_acct_last4` + `bank_acct_token`.
- **Encrypted payloads:** `draft.fields_enc`, `extraction.value_enc`, `outbox.payload` are encrypted blobs.
- **Hash-chained audit:** `audit_log.hash = sha256(prev_hash || canonical(row))`; `GET /audit/verify` recomputes the chain.
- **Versioned rules:** `scheme_version` holds `rule_json`, `rule_hash`, `compiled_sql`, effective dates, drafting model and approving officer.

## 4. Retention (proposed)

| Data | Kept for | Mechanism |
|---|---|---|
| Raw audio | Until it is transcribed | Deleted by the turn handler |
| Document images | 7 days after acknowledgement; 24 h for guest sessions | `purge_after` + nightly job |
| Drafts | 30 days after a final status | `purge_after` |
| Stated facts | The session, unless the citizen consents and links a Family ID | Session expiry |
| LangGraph checkpoints | 24 h for guest threads | TTL delete |
| Audit log | Kept; hashes and redacted payloads only | Append-only |
| Consent receipts | While consent is active, then as the DPDP Rules require | `withdrawn_at` |

> These periods are proposals to confirm against the DPDP Rules before the pilot.
