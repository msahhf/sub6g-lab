#!/usr/bin/env bash
# 00-check-env.sh — pipeline öncesi ortam kontrolü (araçlar, alan, bellek).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

for t in "$LLAMA_QUANTIZE" "$LLAMA_IMATRIX" ollama curl sha256sum; do
  command -v "$t" >/dev/null 2>&1 && printf '  ok    %s\n' "$t" || printf '  EKSİK %s\n' "$t"
done
echo "--- disk ---"; df -h "$WORK_DIR" 2>/dev/null || echo "  WORK_DIR yok: $WORK_DIR"
echo "--- bellek ---"; free -h | head -2
command -v hf >/dev/null 2>&1 && hf auth whoami 2>/dev/null || echo "  hf: kurulu değil ya da giriş yok (opsiyonel)"
