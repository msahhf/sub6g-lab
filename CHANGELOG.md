# Changelog

All notable changes to this project are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); the project follows
[Semantic Versioning](https://semver.org/spec/v2.0.0.html) for its **pipeline/scripts**,
not for the model artifacts (those are named `SUB6G-Bilge-9B-Talimat-<QUANT>[-rN]`).

## [Unreleased]

### Added

- Repository skeleton and compliance layer: README (roadmap-framed), ROADMAP with phase
  acceptance criteria, MEASUREMENTS ledger, HARDWARE profile with memory math,
  MODEL-LICENSE obligations checklist, SECURITY, CONTRIBUTING, AGENTS (hard safety rules +
  canonical git identity), Apache-2.0 LICENSE, NOTICE with third-party and model attribution.
- Vendored upstream license texts: `docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt` and the
  Bilge trademark/naming policy.
- Artifact naming scheme `SUB6G-Bilge-9B-Talimat-<QUANT>` (own distinctive prefix first,
  as required by the model license Part I §1) and publication policy
  (`docs/ARTIFACTS.md`).
- Calibration corpus manifest (`data/calibration/MANIFEST.md`) — identifiers + licenses,
  no redistributed text.
- Baseline measurements recorded: upstream IQ4_XS (5.0 GB, 18–24 tok/s, 82% GPU) and
  re-quantized IQ3_M (4.2 GB, 100% GPU, 34–43 tok/s), IQ3_XXS, Q2_K (failed arithmetic).

### Changed

- (none)

### Fixed

- `scripts/register_ollama.sh`: registered a Gemma-style template (`<|start|>…<|end|>`,
  stop `<end|>`) instead of Bilge-9B-Talimat's ChatML (`<|im_start|>…<|im_end|>`, stop
  `<|im_end|>`), corrupting responses of newly built quants. The script now reproduces the
  upstream template and parameters exactly.

### Deprecated

- Deriving new quants from the already-quantized IQ4_XS file (double quantization).
  Superseded by Phase 2 clean-source rebuild; the old rows stay in the ledger marked
  as such.

### Removed

- (none)

## [0.1.0] — 2026-12-26

Initial public state: pipeline scripts (fetch → imatrix → quantize → register → spot-check),
Phase 1 baseline complete, Phase 2 (clean source rebuild) in progress.
