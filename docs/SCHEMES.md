# Scheme Catalogue

[← Back to README](../README.md)

The first 10 Uttar Pradesh schemes to be encoded as cited rules. Every rule in our files cites its G.O. or official portal page.

> Amounts and limits below are summaries for planning. The encoded rules take their values **from the G.O. itself**, because public sources sometimes disagree.

| # | Scheme | Who qualifies | Benefit | Priority |
|---|---|---|---|---|
| 1 | **Kanya Sumangala** | Girl child; family income up to ₹3 lakh; at most 2 girls per family | ₹25,000 over 6 stages, to the mother's account | Must |
| 2 | **Old-age pension** | Age 60+; income up to ₹46,080 rural or ₹56,460 urban; no other pension | ₹1,000 a month | Must |
| 3 | **Widow pension** (Nirashrit Mahila Pension) | Widowed woman aged 18+; income up to ₹2 lakh; no other pension | ₹1,000 a month | Must |
| 4 | **Divyang pension** | Aged 18+; disability 40% or more; income up to ₹46,080 rural or ₹56,460 urban | ₹1,000 a month | Must |
| 5 | **PM-KISAN** | Landholding farmer family; excludes income-tax payers, pensioners on ₹10,000+/month, practising professionals | ₹6,000 a year | Must |
| 6 | **Samuhik Vivah** | Bride's family income up to ₹3 lakh; UP residents; legal marriage age | ₹1 lakh per couple | Should |
| 7 | **Post-matric scholarship** | Class 11+; income up to ₹2 lakh (General, OBC, Minority) or ₹2.5 lakh (SC, ST) | Fees and maintenance | Should |
| 8 | **CM-YUVA** | Age 21 to 40; UP resident; 8th pass; no bank default | Interest-free loan up to ₹5 lakh + 10% margin-money subsidy | Should |
| 9 | **Free tablet or smartphone** | Student in graduation, PG, diploma, ITI or skill course in UP | A device through the institution; no application | Should |
| 10 | **Pre-matric scholarship** | Class 9 to 10; limits from the 2026-27 notification | Added **live through the admin screen** in the demo | Should |

## Scheme outcomes

Each scheme declares an `outcome`, which controls what the assistant does at the end:

| Outcome | Meaning | Example |
|---|---|---|
| `file` | Fill and file the application | Widow pension |
| `refer_bank` | Prepare documents, refer to a bank | CM-YUVA |
| `register` | Register the citizen for a scheme delivered elsewhere | Free tablet / smartphone |
| `inform` | Explain only | Schemes with no online application |

## File layout (planned)

```text
rules/
├── widow_pension/
│   └── 2026-12-08.1.json
├── kanya_sumangala/
│   └── 2026-12-08.1.json
└── ...
```

See [`specs/widow_pension.example.json`](specs/widow_pension.example.json) for the rule format.
