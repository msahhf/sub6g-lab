# Security Policy

**Built with Bilge** — https://bilge.gov.tr/license

## Scope

This repository ships shell scripts, documentation and build recipes — no hosted service,
no web server, no telemetry. The model weights are published on Hugging Face.

In scope:

- `scripts/*.sh` — download/quantize/register/eval pipeline
- published artifacts on `huggingface.co/muhammedsah/sub6g-lab` (model-card correctness,
  checksum integrity, supply-chain of the GGUFs)
- `data/calibration/MANIFEST.md` — corpus provenance and license screening

Out of scope:

- the upstream base model itself (report to its maintainers / TÜBİTAK BİLGEM)
- Ollama / llama.cpp / llama.cpp quant internals (upstream CVEs → their vendors)
- use of generated outputs in downstream products

## Reporting a vulnerability

- **Do not open a public issue.** Use GitHub private **Security advisories** on this repo
  ("Report a vulnerability"), or email `muhammedsahfidan@gmail.com` with the subject
  prefix `sub6g-lab-sec`.
- Include: affected script/artifact, how to reproduce, and impact. Checksum issues (e.g.
  "a published GGUF does not match SHA256SUMS") count as supply-chain issues — report them
  the same private way.
- Expected response: acknowledgment within ~72 hours; fixes land on `main`, with the
  advisory published after a fix is available.

## Artifact integrity

- Every published `SUB6G-…gguf` must have its SHA256 in `docs/ARTIFACTS.md` before the
  announcement post.
- Downloads in the scripts verify SHA256 before any write into `dist/`; a mismatch aborts
  the pipeline (`scripts/fetch_source.sh`).
- Never re-tag/overwrite a published GGUF under the same name; publish a new revision
  name (`-r2`) instead.

## Safe handling of weights

GGUF files are data parsed by native code; treat them like any binary input from a third
party: verify checksums, run quantization with the buffer limits documented in
`docs/HARDWARE.md`, and don't feed untrusted extra GGUFs into your Ollama instance.
