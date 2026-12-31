# sub6g-lab

Reproducible, low-VRAM quantization pipeline for Turkish LLMs — run on a **6 GB VRAM laptop** (RTX 3050 Laptop + 16 GB RAM), evaluated, and published as Ollama-ready GGUFs.

**Built with Bilge** — [Bilge license & naming policy](https://bilge.gov.tr/license)

[![License: Apache-2.0 (code)](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
[![Model license: bilge-community-1.0](https://img.shields.io/badge/model--license-bilge--community--1.0-orange.svg)](docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt)
[![Hardware](https://img.shields.io/badge/hardware-6%20GB%20VRAM%20%7C%2016%20GB%20RAM-1793D1.svg)](docs/HARDWARE.md)

> **This repository is a roadmap, not a weight host.** It contains the pipeline, the
> decision log, and the measured results. GGUF weights are published on Hugging Face
> under the `SUB6G-` prefix (see [Releases & Artifacts](#releases--artifacts)).

---

## Why this exists

A 9B Turkish instruct model fits on a 6 GB laptop GPU only after aggressive
quantization — and most available quant packs are **double-quantized** (quantized from an
already-quantized file), which quietly costs quality. This project:

1. builds quantized variants **from the highest-precision source reachable on the laptop itself**,
2. measures them on the target hardware instead of trusting the file size,
3. publishes the recipe, the numbers, and the failures.

## Current target

| Item | Value |
| --- | --- |
| Base model | [DenizDius/Bilge-9B-Talimat](https://huggingface.co/DenizDius/Bilge-9B-Talimat) (Türkçe instruct, Qwen3-based) |
| Base license | `bilge-community-1.0` (Apache-2.0 + additional terms) |
| Target hardware | RTX 3050 Laptop 6 GB · 16 GB RAM · zram + 16 GB swapfile |
| Runtime | Ollama (`ollama create` from generated `Modelfile`) |
| Quantizer | `llama-quantize` (llama.cpp) with `--imatrix` + `--max-buffer-size` |

## Measured so far (2026-12-24 → 2026-12-26)

Source of truth: [`docs/MEASUREMENTS.md`](docs/MEASUREMENTS.md). All numbers were produced on
the target laptop, not quoted from upstream.

| Variant | Size | GPU offload | Generation speed | Spot-check verdict |
| --- | --- | --- | --- | --- |
| `IQ4_XS` (upstream) | 5.0 GB | 18 % / 82 % CPU-GPU | 18–24 tok/s | Correct, slowest |
| `SUB6G-…-IQ3_M` (re-quantized from `IQ4_XS`) | 4.2 GB | 100 % GPU | 34–43 tok/s | Correct — current daily driver |
| `SUB6G-…-IQ3_XXS` (re-quantized) | 3.7 GB | 100 % GPU | — | Correct but needlessly verbose |
| `SUB6G-…-Q2_K` (re-quantized) | 3.6 GB | 100 % GPU | — | **Wrong arithmetic — not recommended** |

**Known debt:** the three `SUB6G-` rows above were derived from an already-quantized
`IQ4_XS` file. Rebuilding them from a full-precision source is the main open phase
([ROADMAP → Phase 2](docs/ROADMAP.md)).

## Pipeline

```
Bilge-9B-Talimat (safetensors, BF16)
        │  scripts/fetch_source.sh          (upstream Q8_0 GGUF + upstream .imatrix, SHA256-checked)
        ▼
   Q8_0 GGUF  ──────────────────►  pragmatic high-precision source of truth
        │  scripts/quantize.sh              (llama-quantize --imatrix --max-buffer-size 1024)
        ▼
   SUB6G-Bilge-9B-Talimat-<QUANT>.gguf
        │  scripts/register_ollama.sh       (Modelfile + ollama create)
        ▼
   ollama run sub6g-bilge-9b:<quant>
        │  scripts/spot_check.sh            (tok/s, prompt eval, arithmetic + TR probes)
        ▼
   docs/MEASUREMENTS.md   →   hf upload (see Phase 5)
```

## Quick start

```bash
git clone https://github.com/msahhf/sub6g-lab.git
cd sub6g-lab
cp .env.example .env                 # WORK_DIR, source repo, HF target repo id

./scripts/00-check-env.sh            # tools, disk space, memory sanity
./scripts/fetch_source.sh            # source GGUF + upstream imatrix, SHA256-verified
./scripts/quantize.sh IQ3_M          # writes dist/SUB6G-Bilge-9B-Talimat-IQ3_M.gguf
./scripts/register_ollama.sh IQ3_M
./scripts/spot_check.sh IQ3_M
```

Every script is idempotent, refuses to overwrite an existing artifact without `--force`,
and prints the exact command it is about to run before running it.

## Repository layout

```
sub6g-lab/
├── scripts/                  # pipeline entry points (bash, set -euo pipefail)
├── data/calibration/         # imatrix corpus manifest (ids + licenses; no raw text)
├── dist/                     # build output (git-ignored)
├── docs/
│   ├── ROADMAP.md            # phase plan and acceptance criteria  ← start here
│   ├── ARTIFACTS.md          # naming scheme, HF publication, SHA256 policy
│   ├── MEASUREMENTS.md       # measured numbers on the target laptop
│   ├── HARDWARE.md           # hardware profile, memory math, swap strategy
│   ├── MODEL-LICENSE.md      # Bilge obligations: naming, attribution, no endorsement
│   └── licenses/             # full upstream license + trademark policy text
├── .env.example
├── AGENTS.md                 # hard safety rules + git identity policy for AI agents
├── CHANGELOG.md
├── CONTRIBUTING.md
├── SECURITY.md
├── NOTICE                    # third-party attributions + model attribution
└── LICENSE                   # Apache-2.0 — applies to scripts and docs in this repo
```

## Roadmap

Full version with acceptance criteria: [`docs/ROADMAP.md`](docs/ROADMAP.md).

- **Phase 0 — Repo & license compliance** ✅: repo skeleton, Bilge naming/attribution rules, license files.
- **Phase 1 — Baseline on the laptop** ✅: upstream `IQ4_XS` in Ollama, 18–24 tok/s at 8 K ctx.
- **Phase 2 — Clean source rebuild** ⏳: full-precision GGUF source, no double quantization.
- **Phase 3 — imatrix + quant sweep** ⏳: `IQ3_M`, `IQ3_XXS`, `Q3_K_XS`, `IQ2_M`, all from the Phase 2 source.
- **Phase 4 — Evaluation gate**: arithmetic, Turkish grammar/length, repetition probes; a variant is only "good" if it beats `IQ4_XS` on speed without losing correctness.
- **Phase 5 — Publish**: Hugging Face under `SUB6G-` names + `SHA256SUMS`, Ollama `Modelfile`s.
- **Phase 6 — Domain improvement**: pick one Turkish niche and fine-tune (separate plan).

## Releases & artifacts

Published quantized weights: **Hugging Face** — `muhammedsah/sub6g-lab` (see [`docs/ARTIFACTS.md`](docs/ARTIFACTS.md)).
GitHub does not host the GGUF binaries (multi-GB, and 100 MB per-file limit).

## Licensing (read before redistributing)

- **Code and docs in this repository:** Apache-2.0, see [`LICENSE`](LICENSE).
- **Model weights (any variant of Bilge-9B-Talimat, including quants):** the
  **`bilge-community-1.0`** license — Apache-2.0 plus additional terms. Two obligations
  shape this project:
  1. **Naming** — a derived model must start with our own distinctive name; "Bilge" only
     in a secondary position. Hence `SUB6G-Bilge-9B-Talimat-IQ3_M`, never
     `Bilge-9B-Talimat-IQ3_M` as a standalone product name.
  2. **Attribution** — "Built with Bilge" / "Bilge ile geliştirilmiştir" with a link to
     <https://bilge.gov.tr/license>, prominently, in docs and in the model card.
  No claim of TÜBİTAK / TÜBİTAK BİLGEM endorsement, approval or certification is made or
  implied. Full text: [`docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt`](docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt),
  plain-language summary of our obligations: [`docs/MODEL-LICENSE.md`](docs/MODEL-LICENSE.md).

## Türkçe özet

Bu depo, 6 GB ekran kartı olan bir dizüstünde Türkçe bir 9B modeli (Bilge-9B-Talimat)
çalıştırılabilir GGUF varyantlarına çeviren **tekrarlanabilir bir hattı** ve **yol
haritasını** içerir. Ağırlıklar repoda değil Hugging Face'te durur; repoda betikler, ölçüm
kayıtları ve kararlar var. Bugüne kadar üretilen `IQ3_M` %100 GPU'ya sığıyor ve 34–43
tok/s veriyor; ama mevcut quantlar sıkıştırılmış bir dosyadan türedi — asıl hedef onları
tam hassasiyetli kaynaktan yeniden üretmek (Phase 2). Model lisansı gereği ürün adları
`SUB6G-` ile başlar ve "Built with Bilge" atfı taşır.

## Acknowledgements

- **TÜBİTAK BİLGEM** for the Bilge models — *Built with Bilge*.
- **DenizDius** for the `Bilge-9B-Talimat` fine-tune and its GGUF pack.
- **ggml-org/llama.cpp** for `llama-quantize` / `llama-imatrix`, and **Ollama** for the runtime.
