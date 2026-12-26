#!/usr/bin/env bash
# spot_check.sh — hızlı doğrulama + hız ölçümü (tok/s, offload oranı).
# Kullanım: scripts/spot_check.sh IQ3_M
set -euo pipefail
source "$(dirname "$0")/lib.sh"

QUANT="${1:-}"; [[ -n "$QUANT" ]] || die "kullanım: $0 <QUANT>"
TAG="sub6g-bilge-9b:$(echo "$QUANT" | tr '[:upper:]' '[:lower:]')"
need ollama
ollama list | grep -q "^${TAG%:*}" || die "$TAG kayıtlı değil — önce scripts/register_ollama.sh $QUANT"

OUT_DIR="${DIST_DIR:-$REPO_ROOT/dist}"; mkdir -p "$OUT_DIR"
LOG="$OUT_DIR/spot-$(date +%Y%m%d-%H%M%S).log"

PROMPTS=(
  "Kaç eder 17 kere 23? Sadece sonucu yaz."
  "Türkçe: 'Herkes gitti, ben kalmıştım' cümlesindeki fiilin çekimini kısaca açıkla."
  "İstanbul'un fethini üç cümleyle anlat."
)
for p in "${PROMPTS[@]}"; do
  printf '\n### PROBE: %s\n' "$p" | tee -a "$LOG"
  ollama run "$TAG" "$p" --verbose 2>&1 | tee -a "$LOG"
done
printf '\n### OFFLOAD (ollama ps):\n' | tee -a "$LOG"
ollama ps 2>/dev/null | grep -i bilge | tee -a "$LOG"
info "kayıt: $LOG — sonuçları docs/MEASUREMENTS.md tablosuna işle"
