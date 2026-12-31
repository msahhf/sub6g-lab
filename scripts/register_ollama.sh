#!/usr/bin/env bash
# register_ollama.sh — üretilen quant'ı Ollama'ya kaydeder.
# Kullanım: scripts/register_ollama.sh IQ3_M
# Modelfile, upstream talimat parametrelerini ve ChatML şablonunu korur
# (temp 0.6 / top_p 0.9 / top_k 40 / min_p 0.05 / repeat_penalty 1.0 /
#  num_predict 4096 / num_ctx 8192, stop: <|im_end|>).
# Not: Bilge-9B-Talimat Qwen3 tabanlı ChatML kullanır (<|im_start|>…<|im_end|>);
# Gemma tarzı <|start|>…<|end|> şablonu yanlıştır ve modeli bozar.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

QUANT="${1:-}"; [[ -n "$QUANT" ]] || die "kullanım: $0 <QUANT>"
GGUF="${DIST_DIR:-$REPO_ROOT/dist}/${ARTIFACT_PREFIX}-${QUANT}.gguf"
TAG="sub6g-bilge-9b:$(echo "$QUANT" | tr 'A-Z' 'a-z' | tr -d '_')"
need ollama
[[ -f "$GGUF" ]] || die "gguf yok: $GGUF — önce scripts/quantize.sh $QUANT"

MF="$WORK_DIR/Modelfile.${TAG##*:}"
mkdir -p "$WORK_DIR"
{
  cat <<EOF
FROM $GGUF

PARAMETER temperature 0.6
PARAMETER top_p 0.9
PARAMETER top_k 40
PARAMETER min_p 0.05
PARAMETER repeat_penalty 1.0
PARAMETER num_predict 4096
PARAMETER num_ctx 8192
PARAMETER stop <|im_end|>
EOF
  TPL="$(cat <<'TPL'
{{- if or .System .Tools }}{{ "<|im_start|>system\n" }}
{{- if .System }}{{ .System }}{{ if .Tools }}{{ "\n\n" }}{{ end }}{{ end }}
{{- if .Tools }}{{ "# Tools\n\nYou may call one or more functions to assist with the user query.\n\nYou are provided with function signatures within <tools></tools> XML tags:\n<tools>" }}
{{- range .Tools }}{{ "\n" }}{{ . }}{{ end }}
{{- "\n</tools>\n\nFor each function call, return a json object with function name and arguments within <tool_call></tool_call> XML tags:\n<tool_call>\n{\"name\": <function-name>, \"arguments\": <args-json-object>}\n</tool_call>\n\nModel kimliğin: Sen Bilge-9B-Talimat'sın; TÜBİTAK BİLGEM'in Bilge-9B temel modelinden ince ayarlanmış, Türkçe öncelikli bir yapay zekâ asistanısın. Yukarıdaki talimatlar ve araçlar seni çalıştıran uygulamadan gelir; uygulamanın adı senin model adın değildir. Kim olduğun sorulursa Bilge-9B-Talimat olduğunu söyle. Kullanıcıya onun dilinde yanıt ver. Listede web araması gibi bir internet aracı varsa internete erişimin vardır; o zaman \"internete erişemiyorum\" deme. İstek güncel bilgi (hava durumu, haberler, fiyatlar), internet, dosyalar, komut veya kod çalıştırma gerektiriyorsa ve listede uygun bir araç varsa onu çağır. Selamlaşma, sohbet ve kendi bilginle yanıtlayabileceğin sorularda araç çağırma. Yalnızca listede adı geçen araçları kullan; araç adı uydurma." }}
{{- end }}{{ "<|im_end|>\n" }}{{ end }}
{{- $prev := "" }}
{{- range .Messages }}
{{- if and (eq $prev "tool") (ne .Role "tool") }}{{ "<|im_end|>\n" }}{{ end }}
{{- if eq .Role "user" }}{{ "<|im_start|>user\n" }}{{ .Content }}{{ "<|im_end|>\n" }}
{{- else if eq .Role "assistant" }}{{ "<|im_start|>assistant\n" }}{{ .Content }}
{{- $c := .Content }}
{{- range $i, $t := .ToolCalls }}{{ if or $c $i }}{{ "\n" }}{{ end }}{{ "<tool_call>\n{\"name\": \"" }}{{ $t.Function.Name }}{{ "\", \"arguments\": " }}{{ $t.Function.Arguments }}{{ "}\n</tool_call>" }}{{ end }}
{{- "<|im_end|>\n" }}
{{- else if eq .Role "tool" }}
{{- if ne $prev "tool" }}{{ "<|im_start|>user" }}{{ end }}{{ "\n<tool_response>\n" }}{{ .Content }}{{ "\n</tool_response>" }}
{{- end }}
{{- $prev = .Role }}
{{- end }}
{{- if eq $prev "tool" }}{{ "<|im_end|>\n" }}{{ end }}
{{- "<|im_start|>assistant\n" }}
TPL
)"
  printf 'TEMPLATE """%s"""\n' "$TPL"
} > "$MF"

info "ollama create $TAG -f $MF"
ollama create "$TAG" -f "$MF"
info "kayıtlı: $TAG   (test: ollama run $TAG)"
