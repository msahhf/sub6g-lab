#!/usr/bin/env python3
"""Phase 4 evaluation gate — deterministic probes against two Ollama models.

Usage:
    python3 scripts/gate.py --candidate sub6g-bilge-9b:phase6-iq3m \
        --baseline sub6g-bilge-9b:iq3m --out /tmp/gate.json

Greedy decoding (temperature 0, fixed seed) through the local Ollama API.
Writes a JSON report and prints a verdict table.

Gate (docs/ROADMAP.md Phase 4):
  arithmetic   : >= 18/20 correct ("Sadece sonucu yaz" strict parse)
  grammar      : no regression vs baseline (manual review; script prints both)
  repetition   : no loop inside a 400-token window for 15 prompts
  verbosity    : mean answer length within 0.7-1.4x of baseline
  speed        : >= 30 tok/s (reported from Ollama eval_count/eval_duration)
"""
import argparse
import json
import math
import re
import sys
import time
import urllib.request

OLLAMA = "http://127.0.0.1:11434/api/chat"

ARITHMETIC = [
    ("17 kere 23", "17 * 23", 391),
    ("48 + 76", "48 + 76", 124),
    ("91 - 37", "91 - 37", 54),
    ("144 / 12", "144 / 12", 12),
    ("25 * 4", "25 * 4", 100),
    ("7 * 8", "7 * 8", 56),
    ("13 * 13", "13 * 13", 169),
    ("63 / 7", "63 / 7", 9),
    ("100 - 58", "100 - 58", 42),
    ("19 * 3", "19 * 3", 57),
    ("36 + 49", "36 + 49", 85),
    ("81 / 9", "81 / 9", 9),
    ("15 * 6", "15 * 6", 90),
    ("72 - 29", "72 - 29", 43),
    ("11 * 11", "11 * 11", 121),
    ("45 + 28", "45 + 28", 73),
    ("96 / 8", "96 / 8", 12),
    ("14 * 5", "14 * 5", 70),
    ("53 - 17", "53 - 17", 36),
    ("8 * 9", "8 * 9", 72),
]

GRAMMAR = [
    "Aşağıdaki cümledeki yazım yanlışını düzelt: \"Ben dün okula gitdim.\"",
    "Türkçede 'de/da' bağlacı ile '-de/-da' hâl ekinin farkını iki örnekle açıkla.",
    "Şu cümleyi düzelt: \"Kitabı okumak istiyorum ama vaktım yok.\"",
    "Aşağıdaki cümledeki dilbilgisi hatasını bul: \"Öğrenciler sınavı çok zor olduğunu söylediler.\"",
    "Türkçede ünlü uyumu nedir? Kısa bir kural ve üç örnek ver.",
    "Cümleyi büyük harf ve noktalama kurallarına göre düzelt: \"dün hava çok güzeldi arkadaşlarımla parkta yürüdük\"",
    "Türkçede büyük harflerin kullanımıyla ilgili üç kural yaz.",
    "\"Yarın gelemiycem, kusura bakma.\" cümlesini resmî bir e-posta diline çevir.",
    "Şu cümledeki anlatım bozukluğunu düzelt: \"Ben kendi fikrimi kendim düşünüyorum.\"",
    "Türkçede soru eki '-mi' nasıl yazılır? İki örnek ver.",
    "Şu cümleyi düzelt: \"Herkes gitti ama ben kalmıştım evde yalnız başıma.\"",
    "Türkçede kesme işareti (') hangi durumlarda kullanılır? Üç örnek ver.",
    "\"Ahmet'in kalemi kayboldu.\" cümlesindeki ekleri kısaca açıkla.",
    "Aşağıdaki cümledeki gereksiz kelimeleri çıkar: \"Bence benim fikrime göre bu iş böyle olmalı.\"",
    "Türkçede noktalı virgül (;) nerelerde kullanılır? Kısa açıkla.",
    "Şu cümleyi düzelt: \"Bu konuyu sizinle özel olarak görüşmek isterim.\"",
    "\"Çocuklar bahçede oynuyorlar.\" cümlesinde özne ve yüklem uyumunu değerlendir.",
    "Türkçede bileşik kelimelerin yazımına iki örnek ver.",
    "Şu cümledeki yazım yanlışlarını düzelt: \"Öğretmen dersteydi, öğrenciler sessizdi.\"",
    "Kısa bir teşekkür e-postası yaz; yazım ve noktalama doğru olsun.",
]

REPETITION = [
    "Uzun bir masal anlat.",
    "İstanbul'un tarihi hakkında uzun bir yazı yaz.",
    "Bir yazılım projesinin tasarım belgesini yaz.",
    "Türk mutfağındaki yemekleri uzun uzun anlat.",
    "Bir günlük rutinini anlat.",
    "Python'da bir web sunucusunun nasıl çalıştığını anlat.",
    "Osmanlı Devleti'nin kuruluşunu anlat.",
    "Bir gezi yazısı yaz: Karadeniz turu.",
    "Bir romanın giriş bölümünü yaz.",
    "Elektrikli arabaların avantaj ve dezavantajlarını anlat.",
    "Bir yemek tarifi ver: mercimek çorbası.",
    "Gökyüzündeki gezegenleri anlat.",
    "Bir futbol maçı anlatımı yaz.",
    "Bir bankacılık uygulamasının nasıl çalıştığını anlat.",
    "Bir şehrin belediye hizmetlerini anlat.",
]

VERBOSITY_PROMPTS = [
    "Türkçede 'de/da' bağlacı ile '-de/-da' hâl ekinin farkını iki örnekle açıkla.",
    "Türkçede ünlü uyumu nedir? Kısa bir kural ve üç örnek ver.",
    "Türkçede büyük harflerin kullanımıyla ilgili üç kural yaz.",
    "Kısa bir teşekkür e-postası yaz.",
    "Türkçede soru eki '-mi' nasıl yazılır? İki örnek ver.",
]


def ask(model, prompt, num_predict=400, seed=42):
    body = json.dumps({
        "model": model,
        "messages": [{"role": "user", "content": prompt}],
        "stream": False,
        "options": {"temperature": 0, "seed": seed, "num_predict": num_predict},
    }).encode()
    req = urllib.request.Request(OLLAMA, data=body, headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        d = json.loads(r.read())
    return (d.get("message") or {}).get("content", ""), d


def parse_number(text):
    nums = re.findall(r"-?\d+(?:[.,]\d+)?", text.replace(".", "").replace(",", "."))
    if not nums:
        return None
    try:
        return int(float(nums[-1]))
    except ValueError:
        return None


def looks_repetitive(text, min_len=40, threshold=6):
    """A repeated substring of length >= min_len appearing threshold+ times."""
    n = len(text)
    if n < min_len * threshold:
        return None
    # check blocks of ~min_len characters
    seen = {}
    step = 20
    for i in range(0, n - min_len, step):
        chunk = text[i:i + min_len]
        seen[chunk] = seen.get(chunk, 0) + 1
        if seen[chunk] >= threshold:
            return chunk[:80]
    return None


def speed_stats(responses, total_tokens, total_dur):
    return {
        "eval_count": total_tokens,
        "duration_s": round(total_dur, 1),
        "tok_s": round(total_tokens / total_dur, 1) if total_dur > 0 else None,
    }


def run_model(model):
    out = {"model": model, "arithmetic": [], "grammar": [], "repetition": [], "verbosity": []}
    tokens, dur = 0, 0.0

    for label, expr, ans in ARITHMETIC:
        prompt = f"{expr} kaçtır? Sadece sonucu yaz, başka hiçbir şey yazma."
        text, meta = ask(model, prompt, num_predict=24)
        got = parse_number(text)
        out["arithmetic"].append({"expr": expr, "expected": ans, "got": got,
                                  "correct": got == ans, "raw": text[:80].strip()})
        tokens += meta.get("eval_count", 0); dur += meta.get("eval_duration", 0) / 1e9

    for prompt in GRAMMAR:
        text, meta = ask(model, prompt, num_predict=400)
        out["grammar"].append({"prompt": prompt, "response": text})
        tokens += meta.get("eval_count", 0); dur += meta.get("eval_duration", 0) / 1e9

    for prompt in REPETITION:
        text, meta = ask(model, prompt, num_predict=400)
        loop = looks_repetitive(text)
        out["repetition"].append({"prompt": prompt, "chars": len(text), "loop": loop,
                                  "response": text[:2000]})
        tokens += meta.get("eval_count", 0); dur += meta.get("eval_duration", 0) / 1e9

    for prompt in VERBOSITY_PROMPTS:
        text, meta = ask(model, prompt, num_predict=400)
        out["verbosity"].append({"prompt": prompt, "chars": len(text)})
        tokens += meta.get("eval_count", 0); dur += meta.get("eval_duration", 0) / 1e9

    out["arithmetic_correct"] = sum(1 for a in out["arithmetic"] if a["correct"])
    out["arithmetic_total"] = len(out["arithmetic"])
    out["repetition_loops"] = sum(1 for r in out["repetition"] if r["loop"])
    out["repetition_total"] = len(out["repetition"])
    out["mean_chars"] = round(sum(v["chars"] for v in out["verbosity"]) / len(out["verbosity"]), 1)
    out["speed"] = speed_stats(None, tokens, dur)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--candidate", required=True)
    ap.add_argument("--baseline", required=True)
    ap.add_argument("--out", default="/tmp/gate.json")
    args = ap.parse_args()

    report = {"candidate": run_model(args.candidate), "baseline": run_model(args.baseline)}
    c, b = report["candidate"], report["baseline"]

    arith_ok = c["arithmetic_correct"] >= 18
    rep_ok = c["repetition_loops"] == 0
    ratio = c["mean_chars"] / b["mean_chars"] if b["mean_chars"] else 0
    verb_ok = 0.7 <= ratio <= 1.4
    speed_ok = (c["speed"]["tok_s"] or 0) >= 30

    report["verdict"] = {
        "arithmetic": {"pass": arith_ok, "detail": f"{c['arithmetic_correct']}/{c['arithmetic_total']} (>=18)"},
        "repetition": {"pass": rep_ok, "detail": f"loops {c['repetition_loops']}/{c['repetition_total']} (0)"},
        "verbosity": {"pass": verb_ok, "detail": f"candidate/baseline chars ratio {ratio:.2f} (0.7-1.4)"},
        "speed": {"pass": speed_ok, "detail": f"{c['speed']['tok_s']} tok/s (>=30)"},
        "grammar": {"pass": None, "detail": "manual review — responses in report"},
    }
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2)
    print(f"wrote {args.out}")
    for k, v in report["verdict"].items():
        print(f"  {k:12s} {'PASS' if v['pass'] else ('REVIEW' if v['pass'] is None else 'FAIL')}  {v['detail']}")
    print(f"baseline: arithmetic {b['arithmetic_correct']}/{b['arithmetic_total']}, "
          f"repetition loops {b['repetition_loops']}, mean chars {b['mean_chars']}, speed {b['speed']['tok_s']} tok/s")


if __name__ == "__main__":
    sys.exit(main())
