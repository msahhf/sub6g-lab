#!/usr/bin/env bash
# Shared helpers for sub6g-lab scripts. Sourced, not executed.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[[ -f "$REPO_ROOT/.env" ]] && set -a && source "$REPO_ROOT/.env" && set +a

WORK_DIR="${WORK_DIR:-$HOME/Belgeler/temp/sub6g-lab}"
DIST_DIR="${DIST_DIR:-$REPO_ROOT/dist}"
BASE_REPO="${BASE_REPO:-DenizDius/Bilge-9B-Talimat}"
BASE_GGUF_REPO="${BASE_GGUF_REPO:-DenizDius/Bilge-9B-Talimat-GGUF}"
BASE_GGUF_FILE="${BASE_GGUF_FILE:-Bilge-9B-Talimat-Q8_0.gguf}"
UPSTREAM_IMATRIX="${UPSTREAM_IMATRIX:-Bilge-9B-Talimat.imatrix.gguf}"
ARTIFACT_PREFIX="${ARTIFACT_PREFIX:-SUB6G-Bilge-9B-Talimat}"
LLAMA_QUANTIZE="${LLAMA_QUANTIZE:-llama-quantize}"
LLAMA_IMATRIX="${LLAMA_IMATRIX:-llama-imatrix}"
MAX_BUFFER_MIB="${MAX_BUFFER_MIB:-1024}"
QUANT_THREADS="${QUANT_THREADS:-}"

die()  { printf 'hata: %s\n' "$*" >&2; exit 1; }
info() { printf '>> %s\n' "$*"; }

need() { command -v "$1" >/dev/null 2>&1 || die "eksik araç: $1"; }

require_free_gib() { # <path> <gib>
  local free
  free=$(df --output=avail -BG "$1" 2>/dev/null | tail -1 | tr -dc '0-9') || return 0
  (( free >= $2 )) || die "$1 üzerinde en az $2 GiB boş alan gerekli (şu an ${free} GiB)"
}

sha256_of() { sha256sum "$1" | awk '{print $1}'; }

# Downloads with the hf CLI when logged in, plain HF URLs otherwise.
hf_get() { # <repo_id> <filename> <dest_dir>
  local repo="$1" file="$2" dest="$3"
  mkdir -p "$dest"
  if command -v hf >/dev/null 2>&1 && hf auth whoami >/dev/null 2>&1; then
    info "hf download $repo $file"
    hf download "$repo" "$file" --local-dir "$dest"
  else
    info "indirme (https): $repo/$file"
    curl -fL --retry 3 -C - --fail \
      "https://huggingface.co/$repo/resolve/main/$file" \
      -o "$dest/$(basename "$file")"
  fi
}
