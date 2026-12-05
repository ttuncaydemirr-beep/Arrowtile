#!/usr/bin/env python3
"""Arrowtile — game/assets/icon.svg'den Android simgelerini üretir (1.3.0: "maskot ok" simgesi).
Kullanım: python3 tools/android/make-icons.py [--preview-only]
Çizim: Chromium (Node Playwright, tools/android/render-svg.js); maskeler/önizleme: Pillow.
Çıktı:
  flutter/arrowtile/android/app/src/main/res/mipmap-*/  adaptive ön plan / arka plan / tek renk (temalı) + eski tip (API 24–25) simgeler
  store/play-icon-512.png                                Play mağaza simgesi (512x512, 32 bit RGBA, tam kare)
  flutter/arrowtile/assets/images/icon.png               ana menü logosu (512x512)
  store/icon-maskot/onizleme.png                         maske önizlemeleri (daire, yuvarlak kare, damla, temalı açık/koyu, 48 px)
icon.svg katmanları: <g id="bg"> = arka plan (turkuaz zemin + ışınlar), <g id="fg"> = ön plan (tahta + oklar + maskot + konfeti).
"""
import json, os, re, subprocess, sys, tempfile
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SVG = open(os.path.join(ROOT, 'game', 'assets', 'icon.svg'), encoding='utf-8').read()
RES = os.path.join(ROOT, 'flutter', 'arrowtile', 'android', 'app', 'src', 'main', 'res')
STORE = os.path.join(ROOT, 'store')
LOGO = os.path.join(ROOT, 'flutter', 'arrowtile', 'assets', 'images', 'icon.png')
PREVIEW = os.path.join(STORE, 'icon-maskot', 'onizleme.png')
FONT = os.path.join(ROOT, 'flutter', 'arrowtile', 'assets', 'fonts', 'ReadexPro-Medium.ttf')

DEFS = SVG[SVG.index('<defs>'): SVG.index('</defs>') + len('</defs>')]
m = re.search(r'<g id="bg">(.*?)</g>\s*<g id="fg">(.*)</g>\s*</svg>', SVG, flags=re.S)
if not m: sys.exit('icon.svg beklenen yapıda değil (<g id="bg"> ve <g id="fg"> gerekli)')
BG, FG = m.group(1), m.group(2)

# Adaptive simge: 108 dp tuval; tam görünür alan 72 dp, her maskede korunan güvenli daire 66 dp (512 birimde r ≈ 156).
# Ölçüm (1.3.0): tahta + maskotu çevreleyen en küçük daire merkezi (260, 276), r ≈ 227 → K = 0.72 ile r ≈ 163: maskot ve tahta
# güvenli daireye (köşelerin birkaç pikseli hariç) ve 72 dp daire maskesinin (r ≈ 171) içine sığar; konfeti dış halkada süs.
K, CX, CY = 0.72, 260, 276
# Temalı (tek renk) simge: Sohbet kontrolü (30 Kasım) — ok ucu dairenin üst kenarına değiyordu → %13 küçük (0,72 × 0,87 ≈ 0,63);
# ok ucu ve tahta köşeleri 72 dp daire maskesinin içinde boşlukla kalır (ölçüm make-icons çıktısında yazdırılır).
K_MONO = 0.63

def fit(body, scale, cx=256, cy=256):
    return f'<g transform="translate(256 256) scale({scale}) translate({-cx} {-cy})">{body}</g>'

def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">{DEFS}{body}</svg>'

# Tek renkli (Android 13+ temalı simge) — 1.3.0'da yeni çizildi: tahta çerçevesi + maskot ok silueti (gözler ve gülümseme oyuk,
# göz bebekleri dolu). Yalnızca alfa kullanılır; renk sistemden gelir (sarı/lacivert sorunu oluşmaz).
_BOARD_T = 'translate(262 262) rotate(9) scale(.93) translate(-254 -262)'  # icon.svg'deki tahta grubunun dönüşümü
_ARROW_D = ('M146.0 396.0 L180.0 396.0 Q214.0 396.0 214.0 362.0 L214.0 352.0 Q214.0 318.0 248.0 318.0 L252.0 318.0 '
            'Q286.0 318.0 286.0 284.0 L286.0 168.0')
_HEAD = '384.0,168.0 286.0,62.0 188.0,168.0'
MONO = (
    '<defs>'
    '<mask id="mgap" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><rect width="512" height="512" fill="#fff"/>'
    f'<path d="{_ARROW_D}" stroke="#000" stroke-width="100" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'
    f'<polygon points="{_HEAD}" fill="#000" stroke="#000" stroke-width="66" stroke-linejoin="round"/></mask>'
    '<mask id="mface" maskUnits="userSpaceOnUse" x="0" y="0" width="512" height="512"><rect width="512" height="512" fill="#fff"/>'
    '<ellipse cx="258" cy="122" rx="20" ry="22" fill="#000"/><ellipse cx="314" cy="122" rx="20" ry="22" fill="#000"/>'
    '<path d="M270 151 Q286 172 302 151 Z" fill="#000" stroke="#000" stroke-width="5" stroke-linejoin="round"/></mask>'
    '</defs>'
    f'<g mask="url(#mgap)"><g transform="{_BOARD_T}"><rect x="80" y="196" width="348" height="256" rx="48" fill="none" '
    'stroke="#000" stroke-width="20"/></g></g>'
    '<g mask="url(#mface)">'
    f'<path d="{_ARROW_D}" stroke="#000" stroke-width="74" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'
    f'<polygon points="{_HEAD}" fill="#000" stroke="#000" stroke-width="40" stroke-linejoin="round"/></g>'
    '<circle cx="263" cy="118" r="11.5" fill="#000"/><circle cx="319" cy="118" r="11.5" fill="#000"/>'
)

DENS = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}


def render_all(jobs):
    """[(svg, px, yol)] listesini tek tarayıcı oturumunda çizer."""
    with tempfile.NamedTemporaryFile('w', suffix='.json', delete=False) as f:
        json.dump([{'svg': s, 'px': px, 'out': out} for s, px, out in jobs], f)
    try:
        subprocess.run(['node', os.path.join(ROOT, 'tools', 'android', 'render-svg.js'), f.name], check=True, cwd=ROOT)
    finally:
        os.unlink(f.name)


def shape_mask(size, kind):
    big = size * 4
    mk = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(mk)
    if kind == 'circle':
        d.ellipse((0, 0, big - 1, big - 1), fill=255)
    elif kind == 'rounded':  # yuvarlak kare (eski tip simge)
        d.rounded_rectangle((0, 0, big - 1, big - 1), radius=int(big * 0.18), fill=255)
    elif kind == 'squircle':  # Pixel/One UI benzeri süper elips
        n = 4.0
        pts = []
        import math
        for i in range(720):
            t = 2 * math.pi * i / 720
            c, s = math.cos(t), math.sin(t)
            pts.append(((big / 2) * (1 + (abs(c) ** (2 / n)) * (1 if c >= 0 else -1)),
                        (big / 2) * (1 + (abs(s) ** (2 / n)) * (1 if s >= 0 else -1))))
        d.polygon(pts, fill=255)
    elif kind == 'teardrop':  # damla: sağ üst köşe kare
        r = big // 2
        d.rounded_rectangle((0, 0, big - 1, big - 1), radius=r, fill=255)
        d.rectangle((r, 0, big - 1, r), fill=255)
    return mk.resize((size, size), Image.LANCZOS)


def apply_mask(img, kind):
    out = img.copy()
    out.putalpha(Image.composite(img.getchannel('A'), Image.new('L', img.size, 0), shape_mask(img.size[0], kind)))
    return out


def adaptive(bg, fg, kind, size):
    """108 dp katmanları üst üste koyar, ortadaki 72 dp'yi alır ve şekil maskesi uygular (başlatıcının yaptığı gibi)."""
    full = Image.alpha_composite(bg, fg)
    w = full.size[0]
    cut = int(round(w * 18 / 108))
    view = full.crop((cut, cut, w - cut, w - cut)).resize((size, size), Image.LANCZOS)
    return apply_mask(view, kind)


def themed(mono, dark, size):
    """Android 13+ temalı simge benzetimi: tek renkli katman sistem renkleriyle (açık: koyu yeşil üstüne açık; koyu: tersi)."""
    w = mono.size[0]
    cut = int(round(w * 18 / 108))
    a = mono.getchannel('A').crop((cut, cut, w - cut, w - cut)).resize((size, size), Image.LANCZOS)
    bgc, fgc = ((0x1E, 0x2B, 0x29), (0xB5, 0xE8, 0xDF)) if dark else ((0xD4, 0xEF, 0xEA), (0x10, 0x4A, 0x45))
    base = Image.new('RGBA', (size, size), bgc + (255,))
    ink = Image.new('RGBA', (size, size), fgc + (255,))
    base.paste(ink, (0, 0), a)
    return apply_mask(base, 'circle')


def main():
    tmp = tempfile.mkdtemp(prefix='arrowtile-icons-')
    P = lambda n: os.path.join(tmp, n)
    jobs = [
        (svg(BG), 432, P('bg.png')),
        (svg(fit(FG, K, CX, CY)), 432, P('fg.png')),
        (svg(fit(MONO, K_MONO, CX, CY)), 432, P('mono.png')),
        (SVG, 512, P('full.png')),
        (svg(BG + fit(FG, 0.86, CX, CY)), 512, P('legacy-round.png')),
    ]
    preview_only = '--preview-only' in sys.argv
    if not preview_only:
        for d, f in DENS.items():
            a, l = int(round(108 * f)), int(round(48 * f))
            out = os.path.join(RES, 'mipmap-' + d)
            os.makedirs(out, exist_ok=True)
            jobs += [
                (svg(fit(FG, K, CX, CY)), a, os.path.join(out, 'ic_launcher_foreground.png')),
                (svg(BG), a, os.path.join(out, 'ic_launcher_background.png')),
                (svg(fit(MONO, K_MONO, CX, CY)), a, P(f'mono-{d}.png')),
                (SVG, l, P(f'legacy-{d}.png')),
                (svg(BG + fit(FG, 0.86, CX, CY)), l, P(f'legacy-round-{d}.png')),
            ]
    render_all(jobs)

    if not preview_only:
        for d in DENS:
            out = os.path.join(RES, 'mipmap-' + d)
            mono = Image.open(P(f'mono-{d}.png')).convert('RGBA')
            white = Image.new('RGBA', mono.size, (255, 255, 255, 0))
            white.putalpha(mono.getchannel('A'))
            white.save(os.path.join(out, 'ic_launcher_monochrome.png'), optimize=True)
            for name in ('ic_launcher_foreground.png', 'ic_launcher_background.png'):
                Image.open(os.path.join(out, name)).save(os.path.join(out, name), optimize=True)
            # Android 7.x (API 24–25) eski tip simgeler: 48 dp
            apply_mask(Image.open(P(f'legacy-{d}.png')).convert('RGBA'), 'rounded').save(os.path.join(out, 'ic_launcher.png'), optimize=True)
            apply_mask(Image.open(P(f'legacy-round-{d}.png')).convert('RGBA'), 'circle').save(os.path.join(out, 'ic_launcher_round.png'), optimize=True)
        full = Image.open(P('full.png')).convert('RGBA')
        full.save(os.path.join(STORE, 'play-icon-512.png'), optimize=True)  # Play: tam kare, köşeyi Play yuvarlar
        full.convert('RGB').save(LOGO, optimize=True)                       # menü logosu (köşeyi menü yuvarlar)

    # ---- temalı simge boşluğu: 432 px tuvalde 72 dp daire r = 144 px
    import math
    a = Image.open(P('mono.png')).getchannel('A'); px = a.load(); far = 0.0
    for y in range(a.size[1]):
        for x in range(a.size[0]):
            if px[x, y] > 32: far = max(far, math.hypot(x - 215.5, y - 215.5))
    print(f'temalı simge: merkeze en uzak nokta {far:.0f} px, 72 dp daire 144 px → boşluk {144 - far:.0f} px ({(144 - far) / 4:.1f} dp)')

    # ---- önizleme sayfası
    bg, fg, mono = (Image.open(P(n)).convert('RGBA') for n in ('bg.png', 'fg.png', 'mono.png'))
    big = 216
    cells = [
        ('Daire', adaptive(bg, fg, 'circle', big)),
        ('Yuvarlak kare', adaptive(bg, fg, 'squircle', big)),
        ('Damla', adaptive(bg, fg, 'teardrop', big)),
        ('Temalı (açık)', themed(mono, False, big)),
        ('Temalı (koyu)', themed(mono, True, big)),
        ('Eski tip (Android 7)', apply_mask(Image.open(P('legacy-round.png')).convert('RGBA').resize((big, big), Image.LANCZOS), 'circle')),
    ]
    pad, lab = 28, 44
    W = pad + len(cells) * (big + pad)
    H = 60 + big + lab + 150 + pad
    sheet = Image.new('RGBA', (W, H), (0xEF, 0xEA, 0xE2, 255))
    dr = ImageDraw.Draw(sheet)
    try:
        f1, f2 = ImageFont.truetype(FONT, 22), ImageFont.truetype(FONT, 17)
    except OSError:
        f1 = f2 = ImageFont.load_default()
    dr.text((pad, 18), 'Arrowtile — yeni simge önizlemesi (maskeler, 108 dp katmanlardan; temalı = Android 13+ tek renk)', fill=(0x22, 0x25, 0x2B), font=f1)
    for i, (name, im) in enumerate(cells):
        x = pad + i * (big + pad)
        sheet.alpha_composite(im, (x, 60))
        dr.text((x, 60 + big + 10), name, fill=(0x22, 0x25, 0x2B), font=f2)
    # 48 px (gerçek boyut) açık ve koyu zeminde
    y0 = 60 + big + lab
    dr.text((pad, y0), '48 px (gerçek boy) — açık ve koyu duvar kâğıdı:', fill=(0x22, 0x25, 0x2B), font=f2)
    small = [adaptive(bg, fg, 'circle', 48), adaptive(bg, fg, 'squircle', 48), adaptive(bg, fg, 'teardrop', 48),
             themed(mono, False, 48), themed(mono, True, 48)]
    for j, (zemin, x0) in enumerate((((0xF4, 0xF1, 0xEA), pad), ((0x14, 0x17, 0x1C), pad + W // 2 - pad))):
        dr.rounded_rectangle((x0, y0 + 30, x0 + W // 2 - 2 * pad, y0 + 120), radius=16, fill=zemin + (255,))
        for k, im in enumerate(small):
            sheet.alpha_composite(im, (x0 + 24 + k * 76, y0 + 51))
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    sheet.convert('RGB').save(PREVIEW, optimize=True)
    print('simgeler hazır' if not preview_only else 'önizleme hazır', '→', os.path.relpath(PREVIEW, ROOT))


if __name__ == '__main__':
    main()
