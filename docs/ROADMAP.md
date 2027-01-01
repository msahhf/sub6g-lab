# Roadmap — sub6g-lab

Goal: the best Turkish 9B instruct model that runs on a 6 GB VRAM laptop, produced by a
pipeline anyone can re-run, with honest measured numbers.

Status legend: ✅ done · ⏳ in progress · ⬜ planned

---

## Phase 0 — Repo & license compliance · ✅

**Done**

- Repository skeleton on the house standard (`README`, `CONTRIBUTING`, `SECURITY`,
  `LICENSE` + `NOTICE`, `AGENTS.md`, `docs/`, `CHANGELOG`).
- Bilge obligations captured as enforceable rules ([MODEL-LICENSE.md](MODEL-LICENSE.md)):
  `SUB6G-` prefix on every derived artifact, "Built with Bilge" attribution, no endorsement
  language, upstream license + trademark policy vendored under `docs/licenses/`.
- Decision: weights live on Hugging Face, never in git (multi-GB files, 100 MB per-file limit).

**Acceptance:** a fresh clone shows every obligation in a file — met.

---

## Phase 1 — Baseline on the target laptop · ✅

**Done (2026-12-24)**

- Upstream `Bilge-9B-Talimat-IQ4_XS.gguf` verified by SHA256 (`a2575ad0…3cddfab5`),
  registered in Ollama, 8 K context.
- Measured: 5.0 GB, 18 % GPU / 82 % CPU split, **18–24 tok/s** — correct but too slow to be
  a daily driver.

**Learning that shapes everything after:** a 9B quant must land at **≤ ~4.2 GB** to sit fully
in 6 GB VRAM with a usable context. See [HARDWARE.md](HARDWARE.md).

---

## Phase 2 — Clean source rebuild · ✅ done (2026-12-31, negative result)

**Result:** built `SUB6G-Bilge-9B-Talimat-IQ3_M.gguf` from upstream **Q8_0** (single lossy
pass, upstream imatrix). Measured head-to-head vs the legacy build — **no gain** (same speed,
same arithmetic, mixed qualitative). Double quantization did not visibly damage IQ3_M on this
laptop. Full data: [MEASUREMENTS.md](MEASUREMENTS.md#phase-2--clean-source-rebuild-verdict-2026-12-31).
The strict BF16→F16 path was not needed — the pragmatic Q8_0 source already matches the legacy
build, so an even-higher-precision source would not change the verdict.

**Why:** the first batch was quantized from an already-quantized `IQ4_XS` file
(`--allow-requantize`). That is a double quantization — errors compound and the result is
not reproducible from a pristine source.

**Work**

1. Fetch a high-precision source: either the upstream `Q8_0` GGUF (9.6 GB, cheap) or the
   BF16 safetensors (≈ 18 GB) converted with `convert_hf_to_gguf.py` (exact).
2. If converting: keep the laptop alive — conversion and quantization both run against
   mmap + swap, never a fully resident model (`--max-buffer-size 1024`).
3. Validate the source before trusting it: tokenizer + chat-template match against the
   upstream card, and a perplexity sanity probe on held-out Turkish text.

**Acceptance:** a source GGUF whose metadata hashes match the published upstream
conversion, no `--allow-requantize` anywhere in the pipeline, documented in
`docs/MEASUREMENTS.md` with the exact command lines.

**Note:** `Q8_0` is technically still a quantized type (so `--allow-requantize` is required
to go `Q8_0 → IQ3_M`). It is the pragmatic path; the BF16→F16 conversion is the strict path.
The trade-off is written up in [HARDWARE.md](HARDWARE.md#source-precision-trade-off).

---

## Phase 3 — imatrix + quant sweep · ⬜

- Calibration corpus: Turkish-heavy instruct text, deduplicated, license-screened
  (`data/calibration/MANIFEST.md`).
- `llama-imatrix` over the Phase 2 source, cached as `SUB6G-Bilge-9B-Talimat.imatrix.gguf`.
- Sweep: `IQ4_XS` (control), `IQ3_M`, `IQ3_XXS`, `Q3_K_XS`, `IQ2_M`. One build at a time —
  disk and swap are the bottleneck, not the CPU.

**Acceptance:** every artifact has a recorded size, offload ratio, SHA256 and command line.

---

## Phase 4 — Evaluation gate · ⏳ partially run (2026-12-31)

First real run (Phase 2 comparison): arithmetic 20 items × 2 + Turkish grammar/factual probes
+ speed, temp 0.6 (not yet the strict greedy/fixed-seed 20/20/15 protocol). **Outcome: the
clean IQ3_M tied the daily driver — gate "must beat" not met** (see MEASUREMENTS). A formal
greedy run is still owed if any future variant claims the crown.

A variant is only "good" if it beats the current daily driver on speed **without** losing
correctness. Probes (all greedy, fixed seed):

| Probe | Pass condition |
| --- | --- |
| Arithmetic (20 items) | ≥ 18/20 correct |
| Turkish grammar/spelling (20 items) | no agreement/case regressions vs `IQ4_XS` |
| Repetition (15 items, 400 tokens) | no loop within the generated window |
| Verbosity | mean answer length within 0.7–1.4× of `IQ4_XS` |
| Speed | ≥ 30 tok/s fully offloaded |

**Acceptance:** a verdict table in `docs/MEASUREMENTS.md` naming one winner and the failures.

---

## Phase 5 — Publish · ✅ done (2026-12-31, reproducibility artifact)

Owner decision: publish the clean `SUB6G-…-IQ3_M` as a **reproducible canonical build**
(single documented pass, upstream imatrix) — not as an improvement; no variant has beaten
the daily driver. Live at `muhammedsah/sub6g-lab` (commit `bf369f9`): GGUF (4 249 405 600 B,
LFS SHA256 `0273e94d860d…`), `SHA256SUMS`, `Modelfile`, model card, `LICENSE`, `NOTICE`.

- Hugging Face repo `muhammedsah/sub6g-lab`, artifacts named `SUB6G-Bilge-9B-Talimat-<QUANT>.gguf`.
- `SHA256SUMS` regenerated at upload time; model card carries the "Built with Bilge"
  notice, the license identifier `bilge-community-1.0`, the base-model link, and the
  measured table.
- Per-variant `Modelfile` committed under `modelfiles/`.

**Acceptance:** `hf download` of a published file verifies against `SHA256SUMS`, and
`ollama create` from the published `Modelfile` reproduces the measured speed within 10 %.

---

## Phase 6 — Domain improvement · ✅ done (2027-01-01, gate not passed)

QLoRA v2 finished (loss 1.492), merged and quantized on Kaggle; local Phase 4 gate:
arithmetic 20/20, speed 34.5 tok/s, verbosity 0.72× — but **repetition 1/15 loops (same as
baseline)**, so the variant ties the daily driver rather than beating it. Held-out PPL
7.53 → 4.13 is a real gain. Full table:
[MEASUREMENTS.md](MEASUREMENTS.md#phase-6--turkish-grammarspelling-qlora-2027-01-01) ·
plan/run log: [PHASE6-PLAN.md](PHASE6-PLAN.md). Not promoted; publish is an owner decision.

---

## Standing rules

1. No weight is published before its Phase 4 verdict is recorded.
2. Every published number was measured on this laptop, by a command that is in the repo.
3. Failed variants stay documented (`Q2_K` arithmetic failure is a feature of the record,
   not an embarrassment to delete).
4. Naming and attribution rules in [MODEL-LICENSE.md](MODEL-LICENSE.md) are non-negotiable.
