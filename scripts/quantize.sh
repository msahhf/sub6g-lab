#!/usr/bin/env bash
# quantize.sh — yüksek hassasiyetli kaynaktan tek bir quant üretir.
# Kullanım: scripts/quantize.sh IQ3_M [--force]
# Not: kaynak Q8_0 gibi quant'lı bir tip ise llama-quantize --allow-requantize ister;
# BF16→F16 GGUF kaynağında bu bayrak gerekmez (strict yol, bkz. docs/HARDWARE.md).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

QUANT="${1:-}"; FORCE=""
shift || true
for a in "$@"; do [[ "$a" == "--force" ]] && FORCE=1; done
[[ -n "$QUANT" ]] || die "kullanım: $0 <QUANT> [--force]  (ör. IQ3_M)"

NEEDED="${BASE_GGUF_FILE:-$BASE_GGUF_FILE}"
SRC="$WORK_DIR/source/$(basename "$NEEDED")"
IMX="$WORK_DIR/source/$UPSTREAM_IMATRIX"
OUT_DIR="${DIST_DIR:-$REPO_ROOT/dist}"
OUT="$OUT_DIR/${ARTIFACT_PREFIX}-${QUANT}.gguf"

need "$LLAMA_QUANTIZE"
[[ -f "$SRC" ]] || die "kaynak yok: $SRC — önce scripts/fetch_source.sh"
[[ -f "$IMX" ]] || die "imatrix yok: $IMX — önce scripts/fetch_source.sh"
[[ -f "$OUT" && -z "$FORCE" ]] && die "$OUT var; üzerine yazmak için --force"
mkdir -p "$OUT_DIR"
require_free_gib "$OUT_DIR" 8

ARGS=(--imatrix "$IMX"
      --max-buffer-size "$MAX_BUFFER_MIB")
# quant'lı kaynaktan quant'a: --allow-requantize gerekir (Q8_0, IQ4_XS, …)
case "$NEEDED" in
  *F16*|*f16*|*BF16*|*bf16*) : ;;
  *) ARGS+=(--allow-requantize) ;;
esac
# llama-quantize (yeni CLI): önce bayraklar, sonra model-in model-out tip [işparçacık]
ARGS+=("$SRC" "$OUT" "$QUANT")
[[ -n "${QUANT_THREADS:-}" ]] && ARGS+=("$QUANT_THREADS")

info "çalıştırılıyor: $LLAMA_QUANTIZE ${ARGS[*]}"
info "RAM koruması: --max-buffer-size ${MAX_BUFFER_MIB} MiB (swap kullanımı normal)"
"$LLAMA_QUANTIZE" "${ARGS[@]}"

info "üretildi: $OUT ($(du -h "$OUT" | cut -f1))"
printf '%s  %s\n' "$(sha256_of "$OUT")" "$(basename "$OUT")" | tee -a "$OUT_DIR/SHA256SUMS.local"
