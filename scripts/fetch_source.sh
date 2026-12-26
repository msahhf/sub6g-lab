#!/usr/bin/env bash
# fetch_source.sh — indir + SHA256 doğrula: quant tabanı olarak kullanılacak yüksek
# hassasiyetli GGUF (varsayılan: upstream Q8_0) ve upstream imatrix dosyası.
# Kullanım: scripts/fetch_source.sh [GGUF_DOSYA_ADI]
set -euo pipefail
source "$(dirname "$0")/lib.sh"

NEEDED="${1:-$BASE_GGUF_FILE}"
SRC_DIR="$WORK_DIR/source"
mkdir -p "$SRC_DIR"
require_free_gib "$SRC_DIR" 30

# 1) Kaynak GGUF
if [[ ! -f "$SRC_DIR/$(basename "$NEEDED")" ]]; then
  hf_get "$BASE_GGUF_REPO" "$NEEDED" "$SRC_DIR"
else
  info "zaten var: $SRC_DIR/$(basename "$NEEDED")"
fi

# 2) SHA256 doğrulaması (upstream SHA256SUMS varsa ona karşı)
if [[ -f "$SRC_DIR/$(basename "$NEEDED")" ]]; then
  TMP_SUMS="$(mktemp)"
  if curl -fsSL "https://huggingface.co/$BASE_GGUF_REPO/raw/main/SHA256SUMS" -o "$TMP_SUMS" 2>/dev/null; then
    EXPECTED="$(awk -v f="$NEEDED" '$2==f || $2 ~ ("/"f"$") {print $1}' "$TMP_SUMS" | head -1)"
    ACTUAL="$(sha256_of "$SRC_DIR/$(basename "$NEEDED")")"
    if [[ -n "$EXPECTED" ]]; then
      [[ "$EXPECTED" == "$ACTUAL" ]] || die "SHA256 uyuşmuyor: $NEEDED"
      info "SHA256 doğrulandı ✅  $ACTUAL"
    else
      info "uyarı: SHA256SUMS içinde $NEEDED bulunamadı; doğrulanmadan kullanılıyor"
    fi
  else
    info "uyarı: upstream SHA256SUMS indirilemedi; doğrulama atlandı"
  fi
  rm -f "$TMP_SUMS"
fi

# 3) Upstream imatrix (quant kalitesi için kritik)
if [[ ! -f "$SRC_DIR/$UPSTREAM_IMATRIX" ]]; then
  hf_get "$BASE_GGUF_REPO" "$UPSTREAM_IMATRIX" "$SRC_DIR"
fi

info "hazır. kaynak: $SRC_DIR/$(basename "$NEEDED")"
info "imatrix   : $SRC_DIR/$UPSTREAM_IMATRIX"
