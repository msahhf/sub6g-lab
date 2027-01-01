# Measurements — Target Laptop

> **Built with Bilge** — https://bilge.gov.tr/license
>
> All numbers below were measured on the author's laptop (RTX 3050 Laptop 6 GB + 16 GB RAM).
> They are not vendor claims and not TÜBİTAK claims; see `docs/MODEL-LICENSE.md`.

## Test machine

| Item | Value |
| --- | --- |
| GPU | NVIDIA GeForce RTX 3050 4GB (6 GB VRAM, Ada) |
| RAM | 16 GB (DDR5) |
| Swap | 31 GB (zram + swapfile) |
| CPU | Intel Core i7-13620H |
| OS | CachyOS (Arch-based), kernel linux-cachyos |
| Runtime | Ollama 0.14.x, llama.cpp (system package, Dec 2026) |
| Disk | NVMe, ext4 |

## Method

- Each quant was loaded in Ollama at **8192-token context** (the daily-driver setting),
  single user, no other GPU load.
- Speed: average of three completions of the same Turkish prompt, Ollama-reported
  `eval_rate` (tokens/s), rounded.
- GPU fit: from `ollama ps` processor split — "100% GPU" means the whole model plus KV
  cache stayed in VRAM.
- Correctness: a fixed Turkish probe set (arithmetic, grammar, long-form, repetition)
  reviewed manually; **pass** = no wrong arithmetic and no repetition loop within the
  generated window.

## Results (baseline — 2026-12-24, re-quantized from IQ4_XS)

These rows are the **known-debt batch**: derived from the already-quantized IQ4_XS file.
Phase 2 (ROADMAP) rebuilds them from a high-precision source; rows will be replaced, not
silently edited. Owner decision (2026-12-26): these builds **remain installed** as the A/B
baseline — the clean rebuilds land as separate `sub6g-bilge-9b:<quant>` tags and must beat
these numbers to become the new daily driver.

| Artifact | Size | GPU split | Speed | Verdict |
| --- | --- | --- | --- | --- |
| `Bilge-9B-Talimat-IQ4_XS.gguf` (upstream) | 5.0 GB | 18% CPU / 82% GPU | 18–24 tok/s | correct, but CPU-spills |
| `SUB6G-Bilge-9B-Talimat-IQ3_M.gguf` | 4.2 GB | **100% GPU** | **34–43 tok/s** | **pass — daily driver** |
| `SUB6G-Bilge-9B-Talimat-IQ3_XXS.gguf` | 3.7 GB | 100% GPU | ~40 tok/s | pass but verbose |
| `SUB6G-Bilge-9B-Talimat-Q2_K.gguf` | 3.6 GB | 100% GPU | ~44 tok/s | **fail — arithmetic errors; not recommended** |

## Phase 2 — clean-source rebuild verdict (2026-12-31)

Produced `SUB6G-Bilge-9B-Talimat-IQ3_M.gguf` from the upstream **Q8_0** source
(4.0 GB, SHA256 `0273e94d…968df56`) with the upstream imatrix, single lossy pass
(`--allow-requantize`, `--max-buffer-size 1024`), registered as `sub6g-bilge-9b:iq3m`.
Compared head-to-head against the legacy `bilge-9b-talimat-iq3m` (IQ4_XS → IQ3_M).

| Metric | New (Q8_0 → IQ3_M) | Legacy (IQ4_XS → IQ3_M) | Verdict |
| --- | --- | --- | --- |
| File size | 4.0 GB | 4.2 GB | ~same |
| Offload | 100% GPU | 100% GPU | tie |
| Generation speed | ~35 tok/s | ~35–37 tok/s | tie |
| Arithmetic (20 items, 2 runs) | 18/20* | 19/20* | tie |
| Turkish grammar/factual probes (after template fix) | correct | correct | tie |

\* The two "misses" each round were number-parsing artifacts of a trailing number in a
verbose answer, not arithmetic errors; on the strict "write only the number" run **both
scored 8/8**.

**Template correction (2026-12-31).** The first qualitative run looked odd for the new
build because `register_ollama.sh` had registered it with a Gemma-style template
(`<|start|>…<|end|>`, stop `<end|>`) while Bilge-9B-Talimat is Qwen3/ChatML
(`<|im_start|>…<|im_end|>`). The script now reproduces the upstream ChatML template and
parameters byte-for-byte (`stop <|im_end|>`); re-running the same probes (identity, capital,
grammar correction) gives correct answers on both builds — the earlier "weird" response was
a harness/template bug, not a quantization artifact. The negative result above stands.

**Honest negative result: rebuilding IQ3_M from Q8_0 gave no measurable gain over the
double-quantized build on this laptop.** Speed identical (same size/format), arithmetic
identical, qualitative probes mixed within single-sample noise. Conclusion: at ~3.8 bpw,
IQ3_M is strong enough that the Q8_0-vs-IQ4_XS source difference is below the format's own
error floor — double quantization did not visibly damage *this* variant.

Implications for the roadmap:
- No quality reason to publish the clean IQ3_M as an "upgrade"; it is only more
  reproducible (single documented pass).
- The Phase 4 gate ("must beat the daily driver") is **not** met — speed and correctness tie,
  so the legacy build stays daily driver unless reproducibility alone justifies the switch.
- Tuning quant types will not improve this model further; real gains require Phase 6
  (domain fine-tune). Lower-bit types (IQ2/IQ3_XXS/Q2_K) already failed correctness.

## Findings

1. **Size gate confirmed.** 5.0 GB IQ4_XS spills to CPU; 4.2 GB IQ3_M is the largest variant
   that fits VRAM at 8K context with KV cache. See `docs/HARDWARE.md`.
2. **Double quantization is visible.** Q2_K's arithmetic failures match the expected damage
   of IQ4_XS → Q2_K (two lossy passes). This motivated Phase 2.
3. **IQ3_M is the sweet spot** for this machine: ~2× the speed of IQ4_XS, no measured
   quality regression on the probe set.
4. **Imatrix matters** on the sub-4-bit variants; Q2_K was built with the imatrix and still
   failed arithmetic — a floor effect, not a calibration problem.

## Phase 6 — Turkish grammar/spelling QLoRA (2027-01-01)

Artifact: `SUB6G-Bilge-9B-Talimat-Phase6-IQ3_M.gguf` (3.96 GB, SHA256 `1283ab0521a7…`),
built from the v2 QLoRA adapter (loss 1.492, `<|im_end|>` inside the loss mask) merged on
Kaggle CPU → `Phase6-Q8_0.gguf` (8.94 GB, `4f0bcead4d0a…`) → IQ3_M with upstream imatrix.
Registered locally as `sub6g-bilge-9b:phase6-iq3m`. Held-out perplexity (123 rows, 33 910
assistant tokens): **base 7.530 → v1 4.618 → v2 4.126** (v1 had the `<|im_end|>` masking bug).

Phase 4 gate, greedy seed 42, 8192 ctx, `scripts/gate.py` (2027-01-01):

| Probe | Phase 6 IQ3_M | IQ3_M baseline | Gate |
| --- | --- | --- | --- |
| Arithmetic (20, "only the number") | 20/20 | 20/20 | ✅ (≥ 18) |
| Repetition (15 prompts × 400 tok) | 1 loop ("para transferi yapma"…) | 1 loop ("masalının"…) | ❌ both — tie |
| Verbosity (5 prompts, mean chars) | 432 | 603 | ✅ ratio 0.72 (0.7–1.4) |
| Speed (`eval_rate`, 100% GPU) | 34.5 tok/s | 34.1 tok/s | ✅ (≥ 30) |
| Grammar (20 prompts, manual) | comparable; fixes "gitdim"→"gittim", "vaktım"→"vaktim" cleanly | comparable | tie |

**Verdict: gate not passed — no measurable correctness/speed win over the daily driver.**
The fine-tune's real gain is held-out PPL (−45 % vs base, −11 % vs v1) and less verbose
answers; both models still loop on one long prompt, so the acceptance criterion ("must beat
the daily driver without losing correctness") is not met. Kept as a research variant, not
promoted to daily driver; publication is an owner decision.

## Open measurement tasks

- [ ] Re-measure every variant after the Phase 2 clean-source rebuild.
- [ ] Add perplexity numbers (tr) alongside the qualitative verdicts.
- [ ] Record exact prompt set + seeds in `scripts/spot_check.sh` output for reproducibility.
