# Contributing to Parivar Setu

Thanks for your interest. The project is in its **design phase**; product code is written during the AI Kaushal Hackathon 2026 build window.

## Ground rules

1. **Code decides eligibility, never the model.** Any change that lets a language model produce or alter a verdict will be rejected.
2. **Every rule cites its source.** A scheme rule without a G.O. paragraph or official portal reference cannot be merged.
3. **No real personal data.** Use only the synthetic personas and families in `evals/` and the registry mock. Never commit Aadhaar numbers, bank accounts, mobile numbers or real Family IDs.
4. **Mocks look like the real thing.** Anything standing in for a government system sits behind the same interface the real API will use and is badged `SIMULATED`.

## Adding or changing a scheme rule

1. Add the source G.O. PDF to the prepared assets and record its SHA-256.
2. Create `rules/<scheme_id>/<version>.json` following [`docs/specs/widow_pension.example.json`](docs/specs/widow_pension.example.json).
3. Add boundary personas: at the limit, +₹1, missing facts, intervals crossing the limit, already enrolled.
4. Run the persona suite. **All personas must pass.**
5. Open a pull request; an officer-role reviewer approves, which freezes `rule_hash`.

## Branches and commits

- Branch from `main`: `feat/<area>-<short-name>`, `fix/<area>-<short-name>`, `docs/<topic>`.
- Commit messages in the imperative mood: `Add Kanya Sumangala stage rules`.
- Areas: `graph`, `engine`, `rag`, `voice`, `docs-ai`, `filing`, `web`, `admin`, `mcp`, `evals`.

## Evaluation

Any change touching speech, extraction, RAG or the rule engine should report its eval numbers (see [`docs/EVALUATION.md`](docs/EVALUATION.md)) in the pull request.

## Reporting security issues

See [SECURITY.md](SECURITY.md). Please don't open public issues for vulnerabilities.
