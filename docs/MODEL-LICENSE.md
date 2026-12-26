# Model license obligations (Bilge)

The base model and every quantized derivative of it are **not** Apache-2.0. They are
licensed under **`bilge-community-1.0`**: Apache-2.0 plus additional terms. Full text:
[`licenses/BILGE-COMMUNITY-LICENSE-1.0.txt`](licenses/BILGE-COMMUNITY-LICENSE-1.0.txt),
naming policy: [`licenses/BILGE-TRADEMARK-POLICY.md`](licenses/BILGE-TRADEMARK-POLICY.md).

This file is the operative checklist for this repository. It is a summary, not a
replacement for the license text.

---

## 1. Naming — every derived artifact needs our own name first

The license reserves the name "Bilge", the `Bilge-` prefix and the official variant
suffixes. A derived model **must begin with our own distinctive name**; "Bilge" may only
appear in a secondary position, and the name must not read like an official release.

| | Example |
| --- | --- |
| ❌ Not allowed | `Bilge-9B-Talimat-IQ3_M.gguf` published as our product |
| ✅ Used here | `SUB6G-Bilge-9B-Talimat-IQ3_M.gguf` |
| ✅ Ollama tag | `sub6g-bilge-9b:iq3m` |

`SUB6G` is this project's own identifier. It appears before the model name in filenames,
Hugging Face file listings, `Modelfile` names and Ollama tags.

When we quote or link to the upstream model, we use its real upstream name and link —
nominative reference is fine and expected.

## 2. Attribution — required notice

Every distribution of a derived model and any documentation/product that uses it must
prominently show:

> **Built with Bilge** — https://bilge.gov.tr/license

or the Turkish equivalent **"Bilge ile geliştirilmiştir"**.

Where it appears in this project:

- top of [`README.md`](../README.md)
- the Hugging Face model card for every published artifact
- [`NOTICE`](../NOTICE)

## 3. No endorsement

We do not state or imply that TÜBİTAK or TÜBİTAK BİLGEM approved, tested, certified,
validated, supported or is affiliated with these quantized builds. These are unofficial
community quantizations by an independent developer. The measured numbers in
[`MEASUREMENTS.md`](MEASUREMENTS.md) are ours, on one laptop, and are not upstream claims.

## 4. Trademark

"Bilge" is a TÜBİTAK BİLGEM trademark. We use it only to truthfully identify the origin of
the model, as required by §1–§2 above. No logo use, no impression of sponsorship.

## 5. Acceptable use

The license's acceptable-use terms travel with the weights: the model must not be used or
prompted to produce unlawful content, or content inciting hatred, violence or harassment,
and safety behaviour must not be deliberately disabled. Nothing in this repository's tooling
is designed to bypass model safety behaviour, and published artifacts carry the same
expectation.

## 6. License file distribution

Any redistribution of the weights must ship the license text. The full text is vendored at
[`licenses/BILGE-COMMUNITY-LICENSE-1.0.txt`](licenses/BILGE-COMMUNITY-LICENSE-1.0.txt) and is
copied into the Hugging Face artifact repo alongside the GGUFs.

## 7. What is ours vs what is not

| Asset | License |
| --- | --- |
| Scripts, docs, configs in this repo | Apache-2.0 ([`LICENSE`](../LICENSE)), © Muhammedşah Fidan |
| Base model weights (Bilge-9B-Talimat) | `bilge-community-1.0`, © TÜBİTAK BİLGEM |
| Our quantized weights (`SUB6G-…`) | `bilge-community-1.0` (derivative work) |
| Calibration corpus files | per-source licenses, screened — see [`../data/calibration/MANIFEST.md`](../data/calibration/MANIFEST.md) |
| llama.cpp / Ollama | MIT (third party, see [`NOTICE`](../NOTICE)) |

**Upstream chain note:** `Bilge-9B-Talimat` is a fine-tune of `BILGEM-AI/Bilge-9B-base`,
which is itself built on a Qwen3 base model. Redistributing derivatives must respect that
whole chain, not only the Bilge terms — re-verify each upstream license before a new
publish.
