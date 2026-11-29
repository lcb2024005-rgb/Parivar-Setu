# AI Models

[← Back to README](../README.md)

**One open model per job, tried on our GPU first.** Every model is licence-checked open weights that the State can deploy on its own or IndiaAI GPUs, with **no per-call fees**.

## 1. The four-tier fallback

```mermaid
flowchart LR
    REQ[Model request] --> T1{1 · Our GPU<br/>RTX 4060}
    T1 -- ok --> RES[Result]
    T1 -- "no keys / health > 800 ms / error" --> T2{2 · Kaggle<br/>2 × T4, optional}
    T2 -- ok --> RES
    T2 -- fail --> T3{3 · Hosted API<br/>Groq · Gemini · Bhashini}
    T3 -- ok --> RES
    T3 -- fail --> T4[4 · Replay<br/>recorded responses]
    T4 --> RES
```

- A job moves to the next tier only when a tier is **missing its keys, fails its 800 ms health check, or errors**.
- A failed tier is retried after **60 seconds**.
- Kaggle and API tiers **only ever see synthetic data**. In production, citizen data stays on State GPUs; hosted APIs are used only for jobs with no personal data.
- Kaggle (2 × T4, ~30 GPU-hours/week) is optional: it pre-renders voice prompts before the event and runs live only if Kaggle's terms allow it, stopping after 30 idle minutes.

## 2. Models per job

| Job | 1 · Our GPU (test PC) | 2 · Kaggle, 2 × T4 (optional) | 3 · Hosted API | Production, State GPUs |
|---|---|---|---|---|
| **Understand a turn** (intent, facts, search query) | Gemma 4 E4B, 4-bit QAT, Ollama, 6.1 GB VRAM | Gemma 4 26B A4B (4-bit QAT, 16 GB) or Sarvam-30B (4-bit, 19.6 GB), whichever wins on the dialect set | Groq: Llama 3.3 70B, then gpt-oss-120b; then Gemini Flash-Lite | Bake-off: Sarvam-30B, Gemma 4 31B, gpt-oss-120b, served with vLLM |
| **Compose replies & cited RAG answers** | Same model and prefix | Same | Same | Bake-off winner |
| **Read a document** (fields as JSON with boxes) | Gemma 4 E4B (reads images — no second model on the GPU) | Gemma 4 26B A4B; if Sarvam-30B wins the LLM slot, Gemma 4 12B beside it | Gemini Flash-Lite; Llama 4 Scout on Groq | Gemma 4 31B |
| **Second read of handwritten fields** | TrOCR base (MIT) on CPU, 1.3 GB RAM — Latin script & digits | Gemma 4 26B A4B on a tight crop — Devanagari fields | Gemini Flash-Lite on a tight crop | TrOCR + Gemma 4 31B |
| **Speech to text** | IndicConformer 600M (AI4Bharat, MIT) on CPU, 2.4 GB RAM | IndicConformer on GPU | Bhashini ASR (with IISc Bhojpuri model); Whisper large-v3-turbo on Groq | IndicConformer or IndicWhisper; fine-tuned on Vaani |
| **Voice** | Pre-rendered clips, joined at run time | Indic Parler-TTS (Apache-2.0), live | Bhashini TTS | Veena for Devanagari, Indic Parler-TTS for Urdu |
| **Search embeddings** | multilingual-e5-large-instruct (MIT) on CPU, 2.2 GB RAM | — (index needs one model) | — | Same model |
| **Rerank** (optional) | mMiniLMv2 cross-encoder on mMARCO, ~118M, CPU | — | — | Same, if it earns its place |
| **Draft rules from a G.O.** (offline; officer approves) | Skipped — too small | Gemma 4 26B A4B | gpt-oss-120b on Groq at high reasoning, as cross-check | gpt-oss-120b or Sarvam-105B |
| **Explanations & FAQs in 5 languages** (offline; reviewed) | — | Gemma 4 26B A4B writes Hindi/Awadhi/Bhojpuri; Sarvam-Translate for Urdu & English | Groq, if Kaggle is out of quota | Bake-off winner; Sarvam-Translate or IndicTrans2 |
| **Injection screen** (optional) | Llama Prompt Guard 2, 86M, CPU | — | — | Same, after a licence check |

## 3. The 8 GB VRAM budget (RTX 4060, 32 GB RAM)

| Item | VRAM |
|---|---|
| Desktop and browser | ≈ 0.6 GB |
| Gemma 4 E4B weights | 6.1 GB |
| KV cache at 8K context | ≈ 0.1 GB |
| Ollama and CUDA | ≈ 0.6 GB |
| Spare | ≈ 0.6 GB |
| **Total in use** | **≈ 7.4 of 8 GB** |

Gemma 4 E4B's cache stays tiny because its last 18 layers reuse earlier keys and values and most others use a 512-token window. If measurement says it doesn't fit, the local LLM switches to `gemma4:e2b-it-qat` (4.3 GB) or goes straight to Kaggle.

### On the CPU (RAM)

| Model | Parameters | RAM |
|---|---|---|
| IndicConformer | ≈ 600M | 2.4 GB |
| multilingual-e5-large-instruct | 560M | 2.2 GB |
| TrOCR base handwritten | 334M | 1.3 GB |
| Reranker, if kept | ≈ 118M | ≈ 0.5 GB |
| **Total** | | **≈ 6.4 GB** |

## 4. Configuration

All tiers live in one file — see [`specs/models.example.yaml`](specs/models.example.yaml).

```yaml
order: [local, kaggle, api, replay]
health:
  timeout_ms: 800        # a slower tier is skipped for this call
  retry_after_s: 60      # a failed tier is tried again after this long
capabilities:
  llm:
    local:  { provider: ollama, model: "gemma4:e4b-it-qat", num_ctx: 8192 }
    kaggle: { provider: ollama, model: "gemma4:26b-a4b-it-qat", num_ctx: 16384 }
    api:
      - { provider: groq, model: llama-3.3-70b-versatile }
      - { provider: groq, model: openai/gpt-oss-120b }
      - { provider: gemini, model: gemini-flash-lite }
```

## 5. Models checked and left out (21 Nov 2026)

Each was checked on its Hugging Face model card. **Licence rules them out more often than quality does.**

| Model | What it is | Why it's out |
|---|---|---|
| chandra-ocr-2 (Datalab, 5.3B) | Strongest open OCR on vendor benchmarks (85.8 olmOCR); Hindi 78.4%, Urdu 43.2% | Weights licence bars orgs over $2M revenue/funding except personal/research use; 10.6 GB BF16 won't share the 8 GB card |
| surya-ocr-2.5 (Datalab, 689M) | Small page-OCR and layout model | Same licence family ($5M limit); Hindi 67.6%, Urdu 39.3% |
| sarvam-1 (2.5B) | Base text-completion for 10 Indian languages | Non-commercial; not instruction-tuned; no Urdu |
| sarvam-m (24B) | Mistral Small 3.1 fine-tune, Apache-2.0 | Dense, slow on T4s; no Urdu; Sarvam-30B replaces it |

## 6. Open questions

- Sarvam-30B on Kaggle: confirm llama.cpp runs its official 4-bit build on a T4 beside Gemma 4 12B.
- Sarvam-Translate vs Gemma 4 26B A4B on 30 passages reviewed by a native Urdu speaker.
- Llama Prompt Guard 2 ships under Meta's community licence — check before production.
