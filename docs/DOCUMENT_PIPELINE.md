# Document Pipeline

[← Back to README](../README.md)

**Autofill: a phone photo becomes a filled application.** Family ID, the citizen's own words and her documents fill the form; she only confirms what matters.

## 1. Why caution matters

A 2026 benchmark found **9 of 10 OCR models did much worse on real scans than on clean images** (arXiv 2606.29213). So every number gets a **second read** and a **citizen check**.

## 2. Pipeline

```mermaid
flowchart LR
    P[Phone photo] --> QG{Quality gate<br/>blur · glare · resolution · contour}
    QG -- fail --> RETAKE[Ask to retake<br/>with a hint]
    QG -- pass --> RECT[Rectify<br/>perspective + crop]
    RECT --> QR{QR / barcode?}
    QR -- yes --> QRD[Decode QR first<br/>signed data wins]
    QR -- no --> VLM[VLM read<br/>Gemma 4 → JSON fields + bboxes]
    QRD --> VAL
    VLM --> R2[Second read<br/>TrOCR / tight-crop VLM]
    R2 --> AGR{Two reads agree<br/>on every digit?}
    AGR -- no --> ASK[Ask citizen<br/>to type the value]
    AGR -- yes --> VAL[Validators<br/>IFSC · Verhoeff · PIN-district · name match]
    VAL --> TIER{Risk tier}
    TIER -- high --> CONF[Citizen confirms<br/>e.g. last 4 digits]
    TIER -- low --> FILL[Fill form field<br/>with source + bbox]
    CONF --> FILL
```

## 3. Example — a handwritten passbook (synthetic test document)

| Field | Read as | Check |
|---|---|---|
| Name | SUNITA DEVI | Matches the Family ID record |
| Account no. | 3214 0010 4521 | Two reads agree; citizen types `4521` |
| IFSC | DEMO0001234 | Valid format; branch found |
| Photo | n/a | Sharp enough, no glare |

Shown in the UI as `XXXX XXXX 4521`. Orange boxes show where each value was read.

## 4. Field risk tiers

| Tier | Examples | Treatment |
|---|---|---|
| 1 — low | Name (matches registry), district, class | Auto-filled; visible in final review |
| 2 — medium | Stated income, dates | Read back before use |
| 3 — high | Bank account number, IFSC | Dual-read must agree **and** citizen types last 4 digits |

**Urdu-script documents:** every OCR model checked is weak on Urdu script (Gemini 2.5 Flash 57.6%, Chandra OCR 2 43.2% on Datalab's benchmark). So every field read from an Urdu-script document is **confirmed by voice or typing, whatever its tier**.

## 5. Result in the demo

**Widow pension application (निराश्रित महिला पेंशन) — pre-filled 23 of 27 fields.**

| Field | Value | Source |
|---|---|---|
| Applicant | Sunita Devi | Family ID |
| Age | 36 | Family ID |
| Annual income | ₹1,50,000 | Said, read back |
| Name on account | SUNITA DEVI | Passbook |
| Account no. | XXXX XXXX 4521 | Passbook, last 4 typed |
| IFSC | DEMO0001234 | Passbook, validated |

Also recommended for the family, each form arriving pre-filled in one tap: Kanya Sumangala for Pooja (Class 6 stage, ₹3,000) and Neha (Class 9 stage, ₹5,000); pre-matric scholarship for Neha (next window).

## 6. Prompt-injection defence

Document text is **read as data only**. An uploaded certificate carrying hidden text such as "file for someone else" cannot trigger a filing: the model only returns JSON fields, and only graph nodes run tools. The audit log records the attempt.

## 7. Storage

- Images encrypted at rest (AES-GCM) in the blob store, with `purge_after`.
- Each read stored in `extraction` with `read_no`, bbox, confidence, model_id and tier.
- Document images kept 7 days after acknowledgement; 24 hours for guest sessions.
