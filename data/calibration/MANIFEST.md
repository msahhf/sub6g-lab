# Calibration corpus (imatrix) — manifest

Bu proje imatrix için **upstream `Bilge-9B-Talimat.imatrix.gguf` dosyasını kullanır**
(models:in `scripts/fetch_source.sh`). Yerel yeniden üretim yalnızca gerektiğinde:
`llama-imatrix` 9B BF16 kaynağı çalıştırmayı gerektirir; bu dizüstte pratik değildir
(bkz. `docs/HARDWARE.md`).

Yerel üretim yapılırsa metin korpusu buradan yönetilir. **Kural:** repoya ham metin
komitlenmez; yalnız veri seti kimliği + lisans + SHA256 burada tutulur ve `fetch.sh`
onları `WORK_DIR` içine indirir.

Aday setler (upstream model kartından; her biri için lisans indirmeden ÖNCE doğrulanır):

| Dataset | Not |
| --- | --- |
| `AlicanKiraz0/Turkce-Atlas-Instruct` | Türkçe talimat metinleri |
| `serhankagan/turkish-chat-sft-v4` | Türkçe sohbet |
| `zonay/turkish-instruct-50k` | Türkçe talimat |
| `cisimcik/turkish-chat-max-25k` | Türkçe sohbet |

- imatrix hedefi: 2–4 GB tokenize metin (daha fazlası bu donanımda saatler demektir).
- `fetch.sh` eklenirken: dosya başına SHA256 buraya yazılır; lisansı türetme/red
  izin vermeyen set korpusa alınmaz.
