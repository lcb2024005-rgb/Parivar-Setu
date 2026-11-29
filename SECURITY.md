# Security Policy

Parivar Setu is designed to handle sensitive citizen data (family records, income, bank details). Security and privacy are first-class requirements. See [`docs/RESPONSIBLE_AI.md`](docs/RESPONSIBLE_AI.md) for the full threat model.

## Design commitments

- OTP consent to the Family ID's registered mobile before any family data loads.
- Language models never see names, Aadhaar numbers, account numbers or Family IDs.
- Aadhaar stored only as last 4 digits + HMAC token; bank accounts as last 4 + token.
- Documents, drafts and outbox payloads encrypted at rest (AES-GCM).
- Append-only, hash-chained audit log; Ed25519-signed receipts.
- The MCP server accepts anonymous facts only and rejects identifier patterns.
- Fallback model tiers (Kaggle, hosted APIs) receive synthetic data only.

## Reporting a vulnerability

Please report vulnerabilities privately through GitHub's **"Report a vulnerability"** (Security → Advisories) on this repository. Do not open a public issue. Include steps to reproduce and the impact you observed. We aim to acknowledge reports within 72 hours.

## Scope

This repository currently contains design documents and specifications. All data in it is synthetic.
