# Caching

[← Back to README](../README.md)

**Only deterministic results are cached; personal answers never are.**

Every cache key contains the **version of whatever produced the value**, so approving a new rule makes old entries unreachable **without a purge**. The hackathon keeps app caches in one SQLite table, `kv(key, value, expires_at)`, behind a `Cache` interface; production swaps in Valkey.

**Never cached:** generated answers about a person, anything holding raw PII, and any answer matched by similarity rather than by exact key. (A reviewed FAQ is served by match, but a person wrote it.)

## Every cache, with its key and lifetime

| Layer | What | Key | Lifetime | Cleared by |
|---|---|---|---|---|
| Browser | App shell and fonts | Build hash | Until next deploy | Service-worker update |
| Browser | Fixed voice prompts and numbers | sha256 of the clip | Forever | Nothing: content-addressed |
| Gateway | Responses to POSTs | `Idempotency-Key` | 24 hours | Expiry; a double tap on 2G replays the stored response |
| Gateway | Tier health | Tier + capability | 60 seconds | A failed call marks the tier down |
| App | Registry snapshot | `session_id` | The session, encrypted | Logout, erase, TTL |
| App | Eligibility results | `sha256(facts the rule reads) + rule_version` | The session | A new rule version changes the key |
| App | Explanations in 5 languages | scheme, rule_version, lang, level | Until the rule changes | Generated and reviewed at approval |
| App | Reviewed FAQ answers | `faq_id` | Until the rule changes | Approval |
| App | Retrieval results (chunk ids only) | `sha256(query_hi, scope) + index_version` | 24 hours | A new index version |
| App | Embeddings | `sha256(model_id, header, text)` | Forever | A model change |
| App | Voice audio | `sha256(text, voice, lang, rate)` | Forever | Nothing: content-addressed |
| Model | KV prefix cache in Ollama (vLLM prefix caching in prod) | Byte-identical 3,000-token prefix | While the model stays loaded | Any edit to the prefix |
| Provider | Gemini and Groq prompt caching, where offered | Same stable prefix | Provider-managed | Provider |
| Demo | Record and replay of external calls | `sha256(provider, model, request)` | Demo mode only | `make demo-reset` |
