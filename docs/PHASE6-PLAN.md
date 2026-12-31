# Phase 6 — Turkish language & spelling domain improvement (plan)

Status: ⏳ in progress (started 2026-12-31)
Goal: reduce Turkish grammar/spelling drift and repetition loops measured in Phases 1–4 by
QLoRA fine-tuning `Bilge-9B-Talimat` on a Turkish language/spelling-focused subset, then
re-quantize on the laptop and re-run the Phase 4 gate.

## 1. Data — `serhatkagans/turkish-chat-sft-v4` (Apache-2.0)

Turkish-heavy chat SFT set, 17 082 dialogues, 37 categories. We take the language /
writing / correction categories and drop English replay and tool-calling rows:

| Category | Meaning | Raw rows |
| --- | --- | ---: |
| `dil` | Turkish language knowledge, grammar, error correction | 799 |
| `yazma` | writing tasks (emails, texts, summaries) | 888 |
| `yaratici_duzeltme` | rewriting / editing / correcting texts | 422 |
| `v7e_bicim` | constrained format (poems, exact counts) | 300 |
| `v7e_yazim` | spelling correction of noisy Turkish messages | 60 |
| **Total selected** | | **2 469** |

Cleaning: keep only `user` / `assistant` / `system` messages with non-empty string content
and no `tool_calls`; one broken row dropped → **2 468**. Split per category, seed 42:
`train 2222 / validation 123 / test 123`; the test split is never used in training or
checkpoint selection.

Length profile (characters, selected rows): total p95 ≈ 3 084, max 11 850; assistant p95 ≈
1 858. `max_length=2048` tokens covers the bulk of the set; longer rows are truncated.

## 2. Training — Kaggle Tesla T4, NF4 QLoRA

- Base: `DenizDius/Bilge-9B-Talimat` (Qwen3ForCausalLM, 36 layers, 9B), loaded with
  `BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4",
  bnb_4bit_use_double_quant=True, bnb_4bit_compute_dtype=float16)`, `device_map={"": 0}`.
- LoRA: `r=16, alpha=32, dropout=0.0`, targets `q_proj k_proj v_proj o_proj gate_proj
  up_proj down_proj`, task `CAUSAL_LM`.
- Memory: base weights frozen, gradient checkpointing (`use_reentrant=False`), input-grad
  hook, embedding kept FP16 (same manual setup that kept Gemma 4 on T4 alive).
- Trainer: TRL `SFTTrainer`, Qwen3 ChatML template patched with `{% generation %}` markers
  by `trl.chat_template_utils.get_training_chat_template` → `assistant_only_loss=True`.
- Hyperparameters: 1 epoch, per-device batch 1, grad accumulation 8, lr 1e-4 cosine,
  warmup 25 steps, weight decay 0.01, max grad norm 1.0, `paged_adamw_8bit`, fp16,
  `max_length=2048`, seed 42.
- Gate: 3-step smoke test must give finite loss and log peak VRAM before full training.
  If T4 OOMs → drop `max_length` to 1024 (or reduce LoRA targets) and retry, recorded.
- Expected: ~2 222 train rows → ~278 optimizer steps; checkpoints every 100 steps.

Outputs (`/kaggle/working/phase6_output/`): `adapter/`, `training_summary.json`,
`phase6_dataset.zip` (split JSONL + manifest), `phase6_adapter.zip`. Raw model weights
stay on HF; only the adapter is kept. Adapter is a derivative of Bilge-9B-Talimat →
`bilge-community-1.0`, name starts with `SUB6G-` if published.

## 3. Local merge, quantize, measure (after adapter is downloaded)

1. Merge LoRA into base (CPU/GPU on laptop or Kaggle CPU), save merged BF16/FP16
   safetensors.
2. Convert → GGUF F16, quantize to `IQ3_M` with the upstream imatrix (same pipeline as
   Phase 2, `scripts/quantize.sh`), register as `sub6g-bilge-9b:phase6-iq3m`.
3. Evaluate vs the current IQ3_M baseline:
   - held-out test perplexity (assistant-only, base vs tuned — reference: Gemma 4 E2B
     PPL 23.16 → 4.51),
   - Turkish grammar/spelling probes (fixed seeded set, incl. `dil`/`v7e_yazim` held-out
     examples), repetition (15 items, 400 tokens), verbosity ratio, arithmetic 20 items,
     speed (≥ 30 tok/s, 100 % offload).
4. Acceptance for Phase 6: measurable improvement on Turkish grammar/spelling or
   repetition without losing arithmetic/speed; otherwise record an honest negative result.
5. If it passes, re-run Phase 3–5 gate and publish the winner under `SUB6G-`.

## 4. Open risks

- T4 16 GB VRAM: NF4 9B ≈ 5.5 GB + activations; gradient checkpointing + short seq
  expected to fit, but smoke test is the gate; fallback is shorter `max_length`.
- Kaggle GPU quota: ~23 h/week on this account; keep runs ≤ 2 h and checkpoints resumable.
- Synthetic data (LLM-generated) can amplify style; held-out test + explicit probes keep
  us honest.
- License chain: training data Apache-2.0 (attribution in `NOTICE`/model card); model
  derivative stays `bilge-community-1.0`.
