# Contributing to sub6g-lab

Thanks for interest in the project. This repo is a **measured, reproducible quantization
lab**, not a model zoo — keep it that way.

> **Built with Bilge** — the base model and all derivatives are under the
> `bilge-community-1.0` license. Read [`docs/MODEL-LICENSE.md`](docs/MODEL-LICENSE.md)
> before publishing anything derived.

## Ground rules

1. **No weights in git.** GGUF/safetensors files stay out (`.gitignore` enforces). Publish
   artifacts on Hugging Face (`docs/ARTIFACTS.md`); commit only the recipe, checksums and
   measurements.
2. **Every number in the repo must be measured on a machine we describe.** PRs that add
   results without hardware + command lines won't be merged. Record them in
   `docs/MEASUREMENTS.md` with the exact commands used.
3. **Don't edit old measurement rows** — supersede them. The value of this repo is the full
   history of what was tried, including the failures (see `Q2_K`).
4. **Naming discipline is legal, not cosmetic.** Derived artifacts keep the
   `SUB6G-Bilge-…` form: our prefix first, "Bilge" secondary. Never publish a derivative
   named as if it were an official Bilge release.
5. **Attribution travels.** Any artifact, model card or doc that ships weights must carry
   the "Built with Bilge" notice with the license link.

## Development setup

- Linux (Arch/CachyOS is the reference), any GPU ≥ 6 GB VRAM or CPU-only (slow but fine).
- Dependencies: `llama.cpp` (`llama-quantize`, `llama-imatrix`), `curl`, `sha256sum`,
  optionally `ollama`. On Arch: `pacman -S llama-cpp ollama`.
- `cp .env.example .env` and adjust; `.env` is ignored.

## Workflow

1. Open an issue first for anything bigger than a typo — quant experiments burn hours and
   disk; agree on the scope.
2. Branch from `main` as `<type>/<scope>` (`feat/iq2-xxs-sweep`, `fix/imatrix-fetch`).
3. Scripts must be idempotent: refuse to overwrite existing artifacts unless `--force`.
4. Update `docs/ROADMAP.md` if the phase plan or acceptance criteria change.
5. Open a PR against `main`: what changed, what was measured, on what hardware.

## Commit style

Conventional commits, short and factual:

```
feat(scripts): add build_imatrix.sh with corpus manifest check
docs(measurements): clean-source IQ3_M rebuild results
fix(quantize): lower default max-buffer to 1024 MiB for 16 GB hosts
```

Git identity for this repo is `msahhf <muhammedsahfidan@gmail.com>` (see
[`AGENTS.md`](AGENTS.md)).

## What won't be merged

- Published weights in this repo, links to pirated/re-hosted models.
- "Improved" results without commands or hardware context.
- Artifacts that violate the Bilge naming/attribution rules.
- Tools that bypass the base model's safety behaviour (the license prohibits it; see
  `docs/MODEL-LICENSE.md` §5).

## Questions

Open an issue. Turkish or English — both welcome.
