# Problem & Solution

[← Back to README](../README.md)

## 1. The problem

Uttar Pradesh links **98 welfare schemes across 32 departments** to **Family ID**, which covers about **4 crore families**. Yet a widow in Barabanki who speaks Awadhi still has to find the scheme, the office and the form on her own.

| Fact | Value | Source |
|---|---|---|
| Families linked through Family ID | ~4 crore | NeGD UP state profile |
| Schemes linked to Family ID | 98 | Principal Secretary (Planning), Free Press Journal |
| Ultra-poor families identified, Zero Poverty campaign (Aug 2025) | 13.32 lakh | Zero Poverty reports |
| Of those, covered by schemes (Jul 2026) | 4.25 lakh (32%) | Zero Poverty reports |
| Not yet covered | 9.07 lakh (68%) | derived |

> *"Citizens don't know what they qualify for, can't parse the eligibility fine print, and stall on forms written for Hindi, Urdu, Awadhi or Bhojpuri readers with handwriting or scans involved."*
> — Use Case 2 brief, AI Kaushal Hackathon 2026

### Why existing help falls short

The gap is the **last mile: from eligible to filed**. Discovery tools tell a citizen which schemes *might* suit her. What she lacks is help that:

- knows her **family**,
- explains it in her **dialect**,
- reads her **papers**, and
- **files** the form.

## 2. Sunita's family — today vs. with Parivar Setu

| Step | Today | With Parivar Setu |
|---|---|---|
| Finding schemes | Ask at the block office, a CSC or a cyber café; myScheme lists schemes but doesn't know her family | Every member is checked against every scheme from the Family ID record, with no questionnaire |
| Applying | A separate portal per scheme: `sspy-up.gov.in` for widow pension, `mksy.up.gov.in` for Kanya Sumangala | One conversation fills each official form |
| Documents | Photocopies taken to an office, or uploaded on each portal | A phone photo, checked and read on the spot; risky fields confirmed by her |
| Help | A CSC / cyber-café operator, often for a service charge | Her own voice, in Awadhi; or an operator in assisted mode |
| Cost to her | Travel, a lost day's wages, service charges | **₹0** |
| Time to file | To be measured in the pilot | One conversation; timed in rehearsal |

## 3. The demo persona

**Sunita Devi**, 36, Barabanki — *synthetic*.

| Member | Age | Relation | Outcome |
|---|---|---|---|
| Sunita | 36 | Applicant, widowed | **Widow pension** — eligible, ₹1,000/month |
| Ramkali | 67 | Mother-in-law | Old-age pension — *already receiving, skipped* |
| Pooja | 12 | Daughter, joining Class 6 | **Kanya Sumangala** — eligible, ₹3,000 stage |
| Neha | 15 | Daughter, joining Class 9 | **Kanya Sumangala** — eligible, ₹5,000 stage; pre-matric scholarship next window |

Household income ≈ ₹1.5 lakh/year — *stated by voice and read back*.

### The conversation, step by step

1. **She asks in Awadhi, by voice.** *हमार मनई दुई साल पहिले गुजर गए। दुई बिटिया हैं। हमरे खातिर कौनो योजना है का?* ("My husband passed away two years ago. I have two daughters. Is there any scheme for me?")
2. **The whole family is checked** — 4 members against every encoded scheme.
3. **No duplicates** — Ramkali already gets a pension, so it isn't suggested again.
4. **Next best question** — income settles the most open checks, so it is asked first.
5. **Autofill** — Family ID, her own words and her documents fill **23 of 27 fields**.
6. **Bank details** read from a photographed passbook are confirmed by typing the last 4 digits.
7. **Filed** with the department: application number `NMP/BBK/2026/004521` and a signed QR receipt.

## 4. What the use case asks for, and where we deliver it

| The use case asks for | What we build | Demo timestamp |
|---|---|---|
| Proactive surfacing of schemes | `parivar_scan` checks every family member against every active scheme, then asks the one question that settles the most | 0:20–0:55 |
| Explaining eligibility and documents | Reviewed dialect templates; the **Why panel** with G.O. citations; RAG for "how" and "where" | 0:55–1:05 |
| Reading, translating and completing the form | Document vision + `prepare_draft`; the filled form explained and read back in dialect | 1:05–2:15 |
| Ending in something filed | The outbox files exactly once; a signed QR receipt anyone can verify | 2:15–2:35 |

## 5. How we differ

| What exists | What it does | Where it stops |
|---|---|---|
| **myScheme** (Government of India) | National search and eligibility check across central and state schemes | Doesn't know the family; citizen still applies on each portal |
| **Haqdarshak** | App used by trained field agents to screen citizens and help them apply | Depends on an agent; eligibility from a questionnaire, not Family ID |
| **Jugalbandi** (Microsoft, AI4Bharat, OpenNyAI) | WhatsApp chatbot answering scheme questions in Indian languages | Answers questions; doesn't decide from cited rules or file |
| **CSCs and cyber cafés** | Operators fill forms for citizens | Paid per service; only as good as the operator's knowledge |

### What is new in our approach

1. A **proactive scan of the whole family** from Family ID, with no questionnaire.
2. **Interval eligibility** from vague spoken facts ("about one and a half lakh"), plus choosing the **most useful next question**.
3. **Rules drafted by an LLM** from G.O.s, then persona-tested, **officer-approved and cited**.
4. It **ends in a filed application**, with a receipt anyone can verify.
5. An **MCP server** gives 1076 helpline and CSC agents the same answers as the app.

## 6. The principle: AI does the hard parts; code makes them safe

| AI's jobs | Code's jobs |
|---|---|
| Recognising Awadhi, Bhojpuri, Hindi and Urdu speech | Deciding eligibility, from approved rules that cite the G.O. |
| Pulling facts out of free, vague speech | Validating every fact, number and claim before the citizen hears it |
| Reading handwriting and scans, with boxes showing where each value came from | Filing exactly once, with a signed receipt |
| Drafting eligibility rules from G.O.s, for an officer to approve | |
| Answering "how" and "where" questions with citations | |
| Speaking every reply in the citizen's dialect | |

That split is why **no eligibility verdict ever comes from a model**, and why every verdict can be re-run and checked.
