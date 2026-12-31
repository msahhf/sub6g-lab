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

## Open measurement tasks

- [ ] Re-measure every variant after the Phase 2 clean-source rebuild.
- [ ] Add perplexity numbers (tr) alongside the qualitative verdicts.
- [ ] Record exact prompt set + seeds in `scripts/spot_check.sh` output for reproducibility.
