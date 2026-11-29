#!/usr/bin/env python3
"""1.3.0 iş (1) — uçtan uca (edge-to-edge) ekran denetimi yardımcısı. GEÇİCİ: yalnız dalda, main'e birleştirilmez.

  edge_check.py label <arb> <anahtar>              -> ARB'deki metin için tam eşleşme regex'i
  edge_check.py bars <dumpsys-window.txt>          -> sistem çubuğu / kesik (cutout) alanları "ad x1 y1 x2 y2"
  edge_check.py check <ui.xml> <screen.raw> <bars.txt> <ad>
      -> dokunulabilir öğeler sistem çubuğu/kesik alanıyla çakışıyor mu; üst şeridin rengi uygulama zeminiyle aynı mı
"""
import json
import re
import struct
import sys
import xml.etree.ElementTree as ET


def label(arb, key):
    v = json.load(open(arb, encoding="utf-8"))[key]
    v = re.sub(r"\{[^}]*\}", "PLACEHOLDER", v)
    rx = re.escape(v).replace("PLACEHOLDER", r"[0-9]+")
    print(r"^\s*" + rx + r"\s*$")


def bars(path):
    seen = set()
    txt = open(path, encoding="utf-8", errors="replace").read()
    for m in re.finditer(r"type=(statusBars|navigationBars|displayCutout|captionBar)\s+frame=\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]", txt):
        name = m.group(1)
        x1, y1, x2, y2 = map(int, m.groups()[1:])
        if x2 <= x1 or y2 <= y1:
            continue
        k = (name, x1, y1, x2, y2)
        if k not in seen:
            seen.add(k)
            print(name, x1, y1, x2, y2)


def rect(b):
    m = re.match(r"\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]", b or "")
    return tuple(map(int, m.groups())) if m else None


def inter(a, b):
    return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]


def raw(path):
    data = open(path, "rb").read()
    w, h, _ = struct.unpack("<III", data[:12])
    return w, h, data[len(data) - w * h * 4:]


def px(img, x, y):
    w, h, d = img
    x = max(0, min(w - 1, x)); y = max(0, min(h - 1, y))
    i = (y * w + x) * 4
    return d[i], d[i + 1], d[i + 2]


def check(xml, rawp, barsp, name):
    sys_rects = []
    for line in open(barsp, encoding="utf-8"):
        p = line.split()
        if len(p) == 5:
            sys_rects.append((p[0], tuple(map(int, p[1:]))))
    try:
        root = ET.parse(xml).getroot()
        nodes = list(root.iter("node"))
    except Exception:
        nodes = []
    hits = []
    n_click = 0
    for n in nodes:
        if n.get("clickable") != "true" and n.get("long-clickable") != "true":
            continue
        r = rect(n.get("bounds"))
        if not r or r[2] - r[0] <= 0 or r[3] - r[1] <= 0:
            continue
        # tam ekran kaplayan kök/kapsayıcı düğümler (ör. tahta, arka plan) sayılmaz
        if r[0] <= 0 and r[1] <= 0 and r[3] - r[1] > 1500:
            continue
        n_click += 1
        lab = (n.get("content-desc") or n.get("text") or "?").replace("\n", " / ")[:50]
        for bn, br in sys_rects:
            if inter(r, br):
                hits.append(f"{lab!r} {r} ∩ {bn} {br}")
    print(f"EDGE[{name}]: dokunulabilir öğe={n_click}, sistem alanı={len(sys_rects)}")
    if hits:
        for h in hits:
            print(f"EDGE[{name}]: ÇAKIŞMA  {h}")
    else:
        print(f"EDGE[{name}]: çakışma yok (dokunulabilir öğeler durum çubuğu / kesik / gezinme çubuğu alanına girmiyor)")
    try:
        img = raw(rawp)
    except Exception as e:
        print(f"EDGE[{name}]: ekran okunamadı: {e}")
        return
    w, h, _ = img
    top = [r for bn, r in sys_rects if bn in ("statusBars", "displayCutout") and r[1] <= 0]
    bot = [r for bn, r in sys_rects if bn == "navigationBars" and r[3] >= h - 2]
    tb = max([r[3] for r in top], default=0)
    bb = min([r[1] for r in bot], default=h)
    print(f"EDGE[{name}]: ekran {w}x{h}, üst sistem alanı 0..{tb}px, alt sistem alanı {bb}..{h}px")
    if tb > 0:
        a = px(img, 8, tb // 2)
        b = px(img, 8, tb + 12)
        print(f"EDGE[{name}]: üst şerit rengi {a}, hemen altı {b} → {'uygulama zemini çubuğun arkasına uzanıyor' if max(abs(a[i]-b[i]) for i in range(3)) <= 24 else 'renk farklı (gözle kontrol)'}")
    if bb < h:
        a = px(img, 8, (bb + h) // 2)
        b = px(img, 8, bb - 12)
        print(f"EDGE[{name}]: alt şerit rengi {a}, hemen üstü {b} → {'uygulama zemini çubuğun arkasına uzanıyor' if max(abs(a[i]-b[i]) for i in range(3)) <= 24 else 'renk farklı (gözle kontrol)'}")


def main():
    c = sys.argv[1]
    if c == "label":
        label(sys.argv[2], sys.argv[3])
    elif c == "bars":
        bars(sys.argv[2])
    elif c == "check":
        check(*sys.argv[2:6])
    else:
        sys.exit(2)


if __name__ == "__main__":
    main()
