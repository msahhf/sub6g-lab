# Hardware profile & memory math

Every decision in this project is derived from these measured numbers. If you run the
pipeline on other hardware, re-measure before reusing the thresholds.

---

## Target machine

| Component | Value | Measured how |
| --- | --- | --- |
| GPU | NVIDIA RTX 3050 Laptop, **6 GB** VRAM | `nvidia-smi` |
| RAM | **15 GiB** total; ~8.5 GiB "available" under a normal desktop load | `free -h` |
| Swap | 16 GB swapfile + 15.3 GB zram (`/dev/zram0`) | `swapon --show` |
| Disk | NVMe, ~100 GB free at time of writing | `df -h` |
| OS | CachyOS (Arch-based), `llama-cpp` and `ollama` from pacman | `pacman -Q` |

## The 4.2 GB ceiling

Model weights are only part of the VRAM bill. The rest is KV cache + compute buffers:

```
VRAM budget (6144 MiB)
├── weights                 ← the number we control
├── KV cache @ 8192 ctx     ≈ 0.6–1.0 GiB (9B-class, GQA)
├── compute buffers         ≈ 0.3–0.5 GiB
└── CUDA context / runtime  ≈ 0.3 GiB
```

Empirically, the 5.0 GB `IQ4_XS` pack lands at **18 % GPU / 82 % CPU** offload and
18–24 tok/s: usable, but the CPU hop dominates. The 4.2 GB `IQ3_M` build reaches
**100 % offload** and **34–43 tok/s**. So the working rule is:

> **≤ ~4.2 GB weights = fully offloaded at 8 K context.** Anything larger pays a CPU tax.

Verify per build with `ollama ps` (it prints the actual processor split) rather than
guessing from file size.

## Quantizing a 9B model on 16 GB RAM

The bottleneck is not the CPU, it is holding the source model. Two mechanisms keep it sane:

1. **mmap** — `llama-quantize` maps the source GGUF instead of loading it, so the source is
   page-cache backed and can exceed physical RAM.
2. **`--max-buffer-size`** — caps how many tensor rows stay resident while one tensor is
   quantized. The default **8192 MiB** is far too aggressive on a 16 GB machine that is
   already running a desktop, a browser and a model runtime; this project uses
   **1024 MiB** (`MAX_BUFFER_MIB` in `.env`).

Consequences, stated honestly:

- The build is **swap-heavy and slow** (tens of minutes), and the machine feels sluggish
  while it runs.
- It does **not** OOM at these settings; monitor with `free -h` and
  `systemctl --user show <other-services>`.
- Close VRAM consumers first: an Ollama model left loaded, or LM Studio's server, will
  steal pages and make the run several times slower.

## Source precision trade-off

| Source | On-disk | Faithfulness to BF16 | Needs `--allow-requantize`? | Cost to obtain |
| --- | --- | --- | --- | --- |
| BF16 safetensors → F16 GGUF | ~18 GB + ~18 GB | exact (float→float) | no | download + conversion, ~36 GB free disk |
| Upstream `Q8_0` GGUF | 9.6 GB | extremely close, but still a quantization round-trip | **yes** | one download |
| Upstream `IQ4_XS` GGUF | 5.0 GB | already aggressive — double quantization | **yes** | one download |

- The **strict path** is BF16 → F16 GGUF → target quant. No information-destroying round
  trip, and `--allow-requantize` never appears in the command line.
- The **pragmatic path** is `Q8_0` → target quant. 8-bit weights are close enough to BF16
  that the second round-trip is usually far below the loss of the target quant itself, but
  it *is* a second round-trip, and a project that reports honest numbers has to label it as
  such. Published artifacts state which path produced them.
- Deriving from `IQ4_XS` (how the first batch was made) is **deprecated**: the resulting
  `Q2_K` build failed arithmetic probes, which is exactly the failure mode double
  quantization produces.

## Disk budget

Worst case during the strict path: 18 GB safetensors + 18 GB F16 GGUF + ~4 GB output + a few
GB calibration/imatrix ≈ **42 GB**. Keep ≥ 60 GB free before starting; the scripts refuse to
run below `WORK_DIR` free-space checks in `scripts/fetch_source.sh`.
