# Roadmap & Build Plan

[← Back to README](../README.md) · Visual version: [`roadmap.html`](../roadmap.html)

> **Current phase:** design complete. Product code is written on site during the 24-hour hackathon, from an hour-0 skeleton. Anything that depends on a real government system is **mocked behind the same interface the real API will use**.

## 1. Scope (MoSCoW)

About **56 build hours** remain once sleep, meals, check-ins and the final freeze are counted (4 people × 24 h). The must-haves take about 40 of them, so the golden path runs by **hour 14** and the rest goes to the should-haves, in order.

### Must have
- [ ] Hindi and Awadhi voice
- [ ] Mock Family ID with 3 demo families, plus 2,000 synthetic families for the batch view
- [ ] 5 schemes as approved, cited rules: widow, old-age and Divyang pensions, Kanya Sumangala, PM-KISAN
- [ ] `parivar_scan` and choosing the next question
- [ ] 2 document types: income certificate and bank passbook
- [ ] Official form filled as a PDF, read back to the citizen and approved with consent
- [ ] Mock filing, a signed QR receipt and a page to verify it

### Should have
- [ ] Bhojpuri and Urdu voice
- [ ] RAG for "how" and "where" questions
- [ ] The Why panel with G.O. citations
- [ ] Minimal admin screen: approve a pre-drafted DEMO G.O. rule, see the impact preview, send the alert
- [ ] Assisted mode for a CSC operator or Anganwadi worker
- [ ] The other 5 schemes

### Stretch
- [ ] The MCP server
- [ ] Full officer console with side-by-side clause review
- [ ] Drafting a rule from an uploaded G.O., live
- [ ] The district dashboard

### Out of scope (hackathon)
- Real Family ID, DigiLocker and e-District — mocked behind the real interfaces, badged `SIMULATED`
- WhatsApp and IVR
- Postgres and Valkey
- The live Kaggle tier — voice clips are pre-rendered before the event

## 2. Four checkpoints, one owner per area

**A** leads backend and graph, **B** AI pipelines, **C** frontend, **D** data, rules, demo and pitch.

```mermaid
gantt
    title 24-hour build
    dateFormat HH
    axisFormat %H h
    section Backend & graph (A)
    Contracts, SSE, replay wrapper, rule engine, persona tests :a1, 00, 6h
    Full graph + interrupts, form PDF, outbox, receipt, verify :a2, after a1, 8h
    section AI pipelines (B)
    Hindi & Awadhi speech bake-off on 20 clips :b1, 00, 6h
    Document pipeline :b2, after b1, 8h
    section Frontend (C)
    App shell, chat, push-to-talk :c1, 00, 6h
    Confirmation cards, camera, review screen, receipt :c2, after c1, 8h
    section Data & demo (D)
    Registry with 3 demo families, first 3 schemes :d1, 00, 6h
    Last 2 schemes, explanations, eval sets labelled :d2, after d1, 8h
    section Everyone
    Should-haves, then stretch; evals published :e1, 14, 6h
    Bug fixes, warm replay cache, 5 rehearsals :e2, 20, 4h
```

| Hours | Build | Checkpoint |
|---|---|---|
| 0–6 | Contracts, SSE, replay wrapper, rule engine and persona tests (A); Hindi and Awadhi speech bake-off on 20 recorded clips (B); app shell, chat and push-to-talk (C); registry with 3 demo families and first 3 schemes (D) | **"Hello, Awadhi"**: speak, see the transcript, hear an Awadhi reply; rule tests pass |
| 6–14 | Full graph with both interrupts, document pipeline, form PDF, outbox, receipt and verify page (A, B); confirmation cards, camera, review screen and receipt (C); last 2 schemes, Hindi and Awadhi explanations, eval sets labelled (D) | **Golden path** runs end to end in Awadhi. Record backup video v1 |
| 14–20 | Should-haves in order: admin approval + impact preview, Why panel, RAG, Bhojpuri and Urdu voice, assisted mode; then stretch. Evals run and published | **Feature freeze** at hour 20 |
| 20–24 | Bug fixes only; replay cache warmed; 5 timed rehearsals; backup video v2 | The presenter sleeps for 2 hours |

## 3. Prepared before the event vs. coded on site

| Prepared before | Coded on site |
|---|---|
| Official G.O. and portal PDFs for the 10 schemes, with SHA-256 | Every line of product code, from the hour-0 skeleton |
| Awadhi and Bhojpuri glossary and reviewed reply templates | The rules, encoded from the prepared G.O.s (unless organisers allow pre-encoded data) |
| Voice clips for every fixed line, number and demo name | |
| Recorded eval clips, 30 hand-filled fake documents, screen designs | |
| The test PC, set up and measured with `tools/vram_check.py` | |

> We confirm with the organisers that pre-encoded scheme data, recorded clips and prepared assets are allowed.

## 4. After the hackathon

- WhatsApp and IVR channels (same graph, new adapter)
- Operator mode for CSCs
- Native Bhojpuri and Awadhi voices
- The remaining schemes, through the admin screen
- Bigger open models on State GPUs
- A one-district pilot

## 5. What a one-district pilot needs

1. A **sandbox API** for Family ID lookups
2. The **filing API** of one department, such as the pension portal
3. **GPU time** in the State Data Centre or on IndiaAI compute

## 6. A 90-day pilot in one district

| Weeks | Work | Measured by |
|---|---|---|
| 1–2 | Deploy on State or IndiaAI GPUs, connect Family ID, load-test at the district's peak | Load test passes at 2× expected peak |
| 3–10 | Citizens use the app; operators use assisted mode at CSCs | Applications filed; share of fields auto-filled; time to file; speech error per dialect |
| 11–13 | Compare with a matched district without the pilot | Rejection rate vs comparison district; cost per filed application; citizen complaints |

## 7. Path to production

- **Family ID:** `RegistryClient` switches from the mock to the Planning Department's Family ID APIs, run with CeG.
- **Documents:** DigiLocker and e-District certificates through API Setu — verified rather than read.
- **Aadhaar:** full numbers only in an Aadhaar Data Vault; the app keeps tokens and the last four digits.
- **Consent:** purpose-bound receipts, read-back, erasure and retention limits under the DPDP Act.

## 8. Submission checklist

- [ ] One-page summary PDF
- [ ] Design review as a fit-to-width PDF
- [ ] 60–90 s demo clip, recorded on the replay tier and labelled as such
- [ ] Screen mock-ups
- [ ] Scorecard filled in from our own runs
