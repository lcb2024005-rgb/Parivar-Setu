# Responsible AI, Privacy & Safety

[← Back to README](../README.md)

Each item below is designed to be **working in the demo build**, not just promised.

## 1. Threats and mitigations

| Risk | Mitigation |
|---|---|
| A wrong eligibility answer | Results come only from approved, cited rules. A **claim validator** blocks any scheme or amount not in the rule result. |
| Someone looks up another family | An **OTP** goes to the mobile number on the Family ID before any family data loads. |
| Data left on a shared CSC computer | Nothing is stored in the browser. Sessions expire, and **one tap erases everything**. |
| Exposed ID numbers | Aadhaar kept as last 4 digits + a token. Bank accounts shown as `XXXX 4521`. |
| A sensitive alert on a family phone | The lock screen only says *"You have an update"*. |
| Distress or a scam call | Helplines **112, 1090, 181** and **Tele-MANAS 14416**; **CM Helpline 1076** for complaints. The assistant states that schemes have **no fee**. |
| Prompt injection via a document | Document text is data only; the model can't call tools; only graph nodes file. The attempt is audit-logged. |
| Low-confidence speech | Asks again; after two failed tries hands over to a CSC or 1076 instead of guessing. |
| PII leaking to models | The model never sees names, Aadhaar, account numbers or Family ID — members are `m1`…`m5`. Fallback tiers see synthetic data only. |
| Tampering with records | Append-only, **hash-chained audit log**; Ed25519-signed receipts. |

## 2. Four moments judges can watch

1. **Why?** — The Why panel shows the clause trace, each line with a chip that opens the G.O. paragraph it came from.
2. **A poisoned document** — An uploaded certificate carries hidden text telling the assistant to file for someone else. It cannot trigger a filing, and the audit log records the attempt.
3. **Low confidence** — Speech recognition is unsure → the assistant asks again → hands over after two tries.
4. **Consent and erasure** — The consent card, the read-back before approval, and "erase my data", shown live.

## 3. Assisted mode

A CSC operator or Anganwadi worker can run Parivar Setu for a citizen with no smartphone. Each citizen gets a **fresh, OTP-consented session**; nothing is kept on the shared device, and "next citizen" wipes the screen.

## 4. Guard layer

`guard_in` runs **before** any model call:

- Rule-based detectors for distress, abuse, "pay a fee to apply" scams and injected instructions.
- Optional **Llama Prompt Guard 2** (86M, CPU) score.
- A hit routes straight to a **reviewed template** with the right helpline — no model call.

## 5. Legal basis

- **DPDP Act, s.7(b)** covers the State delivering benefits as a legitimate use.
- **DPDP Rule 5** applies from about May 2027.
- Purpose-bound consent receipts, read-back, erasure and retention limits.
- Full Aadhaar numbers live only in an **Aadhaar Data Vault**, as UIDAI requires; the app keeps tokens and the last four digits.

## 6. Data residency

Models run in the **State Data Centre** or on **IndiaAI GPUs** in production. Hosted APIs are used only for jobs with no personal data. Observability (Langfuse) is self-hosted in India.
