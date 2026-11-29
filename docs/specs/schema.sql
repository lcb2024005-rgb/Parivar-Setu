-- Parivar Setu: draft SQLite schema (design spec, not yet implemented)
-- Moves to PostgreSQL unchanged in shape. See docs/DATABASE.md.

PRAGMA journal_mode = WAL;
PRAGMA foreign_keys = ON;
-- Registry mock (stand-in for the Family ID APIs)
CREATE TABLE family (
  family_id        TEXT PRIMARY KEY CHECK (length(family_id) = 12),
  ration_card_type TEXT CHECK (ration_card_type IN ('AAY','PHH','NONE')),
  district TEXT, block TEXT, gram_panchayat TEXT,
  area             TEXT CHECK (area IN ('rural','urban')),
  mobile_hash      TEXT,
  annual_income    INTEGER, income_source TEXT, income_as_of DATE
);
CREATE TABLE member (
  member_id TEXT PRIMARY KEY, family_id TEXT REFERENCES family,
  name_deva TEXT, name_latn TEXT, relation TEXT, gender TEXT, dob DATE,
  marital_status TEXT, disability_pct INTEGER, social_category TEXT,
  occupation TEXT, current_class INTEGER,
  aadhaar_last4 TEXT, aadhaar_token TEXT,      -- HMAC(aadhaar, vault key), never the raw number
  bank_ifsc TEXT, bank_acct_last4 TEXT, bank_acct_token TEXT, dbt_seeded INTEGER
);
CREATE TABLE enrolment (
  member_id TEXT REFERENCES member, scheme_id TEXT REFERENCES scheme,
  status TEXT, since DATE, PRIMARY KEY (member_id, scheme_id)
);
-- Citizen session
CREATE TABLE session (
  session_id TEXT PRIMARY KEY, thread_id TEXT UNIQUE,
  lang TEXT CHECK (lang IN ('hi','en','ur','bho','awa')),
  channel TEXT CHECK (channel IN ('pwa','whatsapp','ivr','mcp')),
  family_id TEXT,                              -- set only after OTP
  created_at TIMESTAMP, last_seen_at TIMESTAMP, expires_at TIMESTAMP
);
CREATE TABLE consent (
  consent_id TEXT PRIMARY KEY, family_id TEXT, member_id TEXT,
  purposes TEXT,                               -- ["eligibility_check", "application:ksy"]
  data_categories TEXT, notice_version TEXT, lang TEXT, channel TEXT,
  evidence TEXT,                               -- OTP transaction id or tap event id
  granted_at TIMESTAMP, expires_at TIMESTAMP, withdrawn_at TIMESTAMP
);
CREATE TABLE fact (
  member_id TEXT, path TEXT,                   -- 'annual_income', 'current_class'
  value_json TEXT, lo REAL, hi REAL,           -- interval-valued facts
  source TEXT CHECK (source IN ('registry','digilocker','ocr','stated','inferred')),
  confidence REAL, as_of DATE, confirmed_at TIMESTAMP,
  evidence_doc_id TEXT, evidence_bbox TEXT,
  PRIMARY KEY (member_id, path)
);
CREATE TABLE document (
  doc_id TEXT PRIMARY KEY, session_id TEXT REFERENCES session,
  doc_type TEXT, sha256 TEXT, enc_path TEXT,   -- AES-GCM file in the blob store
  quality_json TEXT,                           -- blur, glare, resolution, contour
  uploaded_at TIMESTAMP, purge_after TIMESTAMP
);
CREATE TABLE extraction (
  doc_id TEXT REFERENCES document, field TEXT,
  read_no INTEGER,                             -- 1 = VLM, 2 = second read
  value_enc BLOB, bbox TEXT, confidence REAL, handwritten INTEGER,
  model_id TEXT, tier TEXT,                    -- local | kaggle | api
  PRIMARY KEY (doc_id, field, read_no)
);
CREATE TABLE draft (
  draft_id TEXT PRIMARY KEY, thread_id TEXT, family_id TEXT, member_id TEXT,
  scheme_id TEXT, rule_version TEXT, version INTEGER NOT NULL,
  fields_enc BLOB,                             -- encrypted canonical JSON of fields
  content_hash TEXT, approved_hash TEXT,
  status TEXT CHECK (status IN ('DRAFT','CONFIRMING','APPROVED','QUEUED',
                                'SUBMITTED','ACKNOWLEDGED','REJECTED','FAILED')),
  idempotency_key TEXT UNIQUE, application_no TEXT, consent_id TEXT,
  created_at TIMESTAMP, updated_at TIMESTAMP, purge_after TIMESTAMP,
  FOREIGN KEY (scheme_id, rule_version) REFERENCES scheme_version
);
CREATE TABLE outbox (
  idem_key TEXT PRIMARY KEY, draft_id TEXT REFERENCES draft, payload BLOB,
  status TEXT CHECK (status IN ('PENDING','INFLIGHT','DELIVERED','FAILED')),
  attempts INTEGER DEFAULT 0, next_try_at TIMESTAMP, last_error TEXT, response_json TEXT
);
-- Schemes
CREATE TABLE scheme (
  scheme_id TEXT PRIMARY KEY, names_json TEXT, department TEXT, portal_url TEXT,
  outcome TEXT CHECK (outcome IN ('file','refer_bank','register','inform'))
);
CREATE TABLE scheme_version (
  scheme_id TEXT REFERENCES scheme, version TEXT,      -- '2026-12-08.1'
  status TEXT CHECK (status IN ('draft','tested','approved','active','superseded')),
  rule_json TEXT NOT NULL, rule_hash TEXT NOT NULL,
  compiled_sql TEXT,                                   -- DuckDB batch form
  effective_from DATE, effective_to DATE,
  drafted_by_model TEXT, approved_by TEXT, approved_at TIMESTAMP,
  PRIMARY KEY (scheme_id, version)
);
CREATE TABLE clause (
  scheme_id TEXT, version TEXT, clause_id TEXT,
  rule_json TEXT, go_no TEXT, para TEXT, source_sha256 TEXT, page INTEGER,
  PRIMARY KEY (scheme_id, version, clause_id),
  FOREIGN KEY (scheme_id, version) REFERENCES scheme_version
);
CREATE TABLE persona_run (
  scheme_id TEXT, version TEXT, persona_id TEXT,
  expected TEXT, actual TEXT, passed INTEGER, run_at TIMESTAMP,
  PRIMARY KEY (scheme_id, version, persona_id)
);
CREATE TABLE explanation (
  scheme_id TEXT, version TEXT, lang TEXT, level TEXT,  -- 'simple' or 'full'
  text TEXT, audio_sha256 TEXT, reviewed_by TEXT,
  PRIMARY KEY (scheme_id, version, lang, level)
);
CREATE TABLE faq (
  faq_id TEXT PRIMARY KEY, scheme_id TEXT, version TEXT, lang TEXT,
  question TEXT, answer TEXT, cites_json TEXT, reviewed_by TEXT
);
-- Knowledge
CREATE TABLE source_doc (
  sha256 TEXT PRIMARY KEY, url TEXT, kind TEXT,        -- go | faq | guide
  title TEXT, pages INTEGER, legacy_font INTEGER, fetched_at TIMESTAMP, blob_path TEXT
);
CREATE TABLE version_source (
  scheme_id TEXT, version TEXT, sha256 TEXT REFERENCES source_doc,
  PRIMARY KEY (scheme_id, version, sha256)
);
CREATE TABLE chunk (
  chunk_id TEXT PRIMARY KEY,                           -- sha256(header || text)
  sha256 TEXT REFERENCES source_doc, scheme_id TEXT, version TEXT,
  kind TEXT CHECK (kind IN ('clause','table','faq','procedure')),
  section_path TEXT, para TEXT, page INTEGER, lang TEXT,
  header TEXT, text TEXT, tokens INTEGER
);
CREATE TABLE embedding (
  chunk_id TEXT REFERENCES chunk, model_id TEXT,
  vector BLOB,                                         -- 1024 x float32, L2-normalised
  PRIMARY KEY (chunk_id, model_id)
);
CREATE TABLE index_version (
  index_id TEXT PRIMARY KEY,                           -- sha256 of the sorted chunk ids
  built_at TIMESTAMP, chunk_count INTEGER, active INTEGER
);
-- Platform
CREATE TABLE audit_log (                               -- append-only, hash-chained
  seq INTEGER PRIMARY KEY AUTOINCREMENT, ts TIMESTAMP,
  actor TEXT,                                          -- citizen:<session> | assistant | officer:<id> | system | mcp:<client>
  event_type TEXT, session_id TEXT, family_id_hash TEXT, draft_id TEXT,
  model_id TEXT, prompt_version TEXT, rule_version TEXT,
  input_hash TEXT, output_hash TEXT, payload_redacted TEXT,
  prev_hash TEXT, hash TEXT                            -- sha256(prev_hash || canonical(row))
);
CREATE TABLE kv (key TEXT PRIMARY KEY, value BLOB, expires_at TIMESTAMP);
CREATE TABLE idem_request (
  key TEXT PRIMARY KEY, session_id TEXT, status INTEGER, body BLOB, created_at TIMESTAMP
);
CREATE TABLE mcp_client (
  client_id TEXT PRIMARY KEY, token_sha256 TEXT, scopes TEXT,
  rpm_limit INTEGER, created_at TIMESTAMP, revoked_at TIMESTAMP
);
CREATE TABLE notification (
  notification_id TEXT PRIMARY KEY, family_id_hash TEXT, scheme_id TEXT, version TEXT,
  channel TEXT, text_key TEXT, sent_at TIMESTAMP, read_at TIMESTAMP
);
CREATE TABLE eval_run (
  run_id TEXT PRIMARY KEY, suite TEXT, metric TEXT, value REAL, n INTEGER,
  git_sha TEXT, run_at TIMESTAMP
);
CREATE INDEX fact_member      ON fact(member_id);
CREATE INDEX outbox_due       ON outbox(status, next_try_at);
CREATE INDEX chunk_scope      ON chunk(scheme_id, version, kind);
CREATE INDEX audit_session    ON audit_log(session_id);
CREATE INDEX document_purge   ON document(purge_after);
CREATE INDEX kv_expiry        ON kv(expires_at);
-- Portal mock: a separate SQLite file owned by portal_mock/
CREATE TABLE application (
  idem_key TEXT PRIMARY KEY, application_no TEXT UNIQUE,
  scheme_id TEXT, payload BLOB, status TEXT, response_json TEXT, received_at TIMESTAMP
);
