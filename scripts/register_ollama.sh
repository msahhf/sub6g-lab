#!/usr/bin/env bash
# register_ollama.sh — üretilen quant'ı Ollama'ya kaydeder.
# Kullanım: scripts/register_ollama.sh IQ3_M
# Modelfile, upstream talimat parametrelerini korur (temp 0.6 / top_p 0.9 / top_k 40 /
# min_p 0.05 / repeat_penalty 1.0 / num_predict 4096 / num_ctx 8192, stop: <end|>).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

QUANT="${1:-}"; [[ -n "$QUANT" ]] || die "kullanım: $0 <QUANT>"
GGUF="${DIST_DIR:-$REPO_ROOT/dist}/${ARTIFACT_PREFIX}-${QUANT}.gguf"
TAG="sub6g-bilge-9b:$(echo "$QUANT" | tr '[:upper:]' '[:lower:]')"
need ollama
[[ -f "$GGUF" ]] || die "gguf yok: $GGUF — önce scripts/quantize.sh $QUANT"

MF="$WORK_DIR/Modelfile.${TAG##*:}"
mkdir -p "$WORK_DIR"
cat > "$MF" <<EOF
FROM $GGUF

PARAMETER temperature 0.6
PARAMETER top_p 0.9
PARAMETER top_k 40
PARAMETER min_p 0.05
PARAMETER repeat_penalty 1.0
PARAMETER num_predict 4096
PARAMETER num_ctx 8192
PARAMETER stop <end|>

TEMPLATE """{{ if .System }}<|start|>system{{ "\n" }}{{ .System }}<|end|>{{ "\n" }}{{ end }}{{ if .Prompt }}<|start|>user{{ "\n" }}{{ .Prompt }}<|end|>{{ "\n" }}{{ end }}<|start|>assistant{{ "\n" }}{{ .Response }}<|end|>"""
EOF

info "ollama create $TAG -f $MF"
ollama create "$TAG" -f "$MF"
info "kayıtlı: $TAG   (test: ollama run $TAG)"
