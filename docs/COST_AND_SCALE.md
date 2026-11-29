# Cost & Scale

[← Back to README](../README.md)

**No model fees.** GPU time for one assisted session, at about ₹92/hour for an H100 on IndiaAI.

## 1. Cost of one assisted session ≈ ₹1.0

| Component | Cost |
|---|---|
| Voice output | ₹0.48 |
| Language model | ₹0.32 |
| Speech recognition | ₹0.16 |
| Document reading | ₹0.08 |
| **Total** | **≈ ₹1.04** |

| Approach | Cost per filed application |
|---|---|
| Paid APIs | ₹3–6 |
| Open models (ours) | ₹1–2.5 |
| Open models on IndiaAI GPUs | **≈ ₹1** |
| Open models at commercial GPU rates | ≈ ₹2.5 |
| **Cost to the citizen** | **₹0** |

## 2. How ≈ ₹1 per application is worked out

| Assumption | Value |
|---|---|
| Year-1 assisted sessions | 1 crore (each one discovery + one filed application) |
| Per session | 14 LLM turns of ≈ 4,000 input tokens (3,000 cached), 3 min of speech, 2 documents |
| Peak load | 10% of a day's ≈ 27,400 sessions in the busiest hour → **≈ 450 concurrent** |
| GPUs for that peak | **13**: 4 LLM, 2 speech recognition, 6 voice, 1 documents |
| GPU-hours a year | 13 × 8,760 = 1,13,880 |
| At ₹92/hour (IndiaAI) | ≈ ₹1.05 crore/year → **≈ ₹1.05 per session** |
| At ₹218/hour (commercial) | ≈ ₹2.48 crore/year → **≈ ₹2.5 per session** |

GPUs are billed around the clock but sized for the busiest hour, so this **overstates** the cost at average load.

## 3. Why it scales

- **Data stays with the State:** models run in the State Data Centre or on IndiaAI GPUs.
- **Modest load:** 1 crore sessions a year ≈ 450 people at once at peak.
- **Stateless workers** behind Valkey in production; SQLite → Postgres keeps the same schema shape.
- **Batch eligibility** across the whole registry runs as compiled SQL in DuckDB (target: 10 lakh synthetic families, timed on stage).
