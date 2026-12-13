"""Mağaza ekran görüntüleri (yazılı, 1080x1920). Ham ekranlar: store/screenshots-raw/<dil>/ (tools/android/make-store-assets.py).
Başlıklar: captions.json. Çalıştırma: python3 store/captions/build.py <tr|en|de|ar|es|pt|ru|id>  (Playwright + Chrome; CHROME ortam değişkeni)
Çıktı: store/screenshots/<dil>/01..07-*.png -> tools/play_listing.py bunları yükler. Renkler: simge mavisi + design/colors.json (vurgu kutusu accent #1E7A78; sahip kararı 29.11.2026, sarı yerine)."""
import sys, os, json, pathlib, asyncio, tempfile
from playwright.async_api import async_playwright
REPO = pathlib.Path(__file__).resolve().parents[2]
OUT = REPO/'store/screenshots'
TMP = pathlib.Path(tempfile.mkdtemp())
FONT = REPO/'game/assets/fonts/ReadexPro-VF.ttf'
CYR = REPO/'flutter/arrowtile/assets/fonts'  # Readex Pro'da Kiril yok; oyundaki gibi Onest yedek yazı tipi (OFL)
lang = sys.argv[1] if len(sys.argv) > 1 else 'tr'
slides = json.load(open(pathlib.Path(__file__).with_name('captions.json'), encoding='utf-8'))[lang]
rtl = lang == 'ar'
NAMES = ['01-asiri-zor-seviye','02-kolay-seviye','03-gunluk-tahta','04-harita','05-gunluk-bulmaca','06-menu','07-siralama']
TPL = """<!doctype html><html dir="{dir}"><head><meta charset="utf-8"><style>
@font-face{{font-family:Readex;src:url('file://{font}');font-weight:160 700}}
@font-face{{font-family:Onest;src:url('file://{cyr}/OnestCyrillic-Regular.ttf');font-weight:400}}
@font-face{{font-family:Onest;src:url('file://{cyr}/OnestCyrillic-Bold.ttf');font-weight:700}}
*{{margin:0;box-sizing:border-box}}
body{{width:1080px;height:1920px;overflow:hidden;font-family:Readex,Onest;
 background:radial-gradient(120% 70% at 50% 0%,#3A72C8 0%,#2A60B5 45%,#1F4C96 100%);position:relative}}
.deco{{position:absolute;inset:0;opacity:.10}}
.cap{{position:absolute;top:120px;left:70px;right:70px;text-align:center;color:#fff}}
h1{{text-wrap:balance;font-weight:700;font-size:86px;line-height:1.3;letter-spacing:-1px}}
h1 em{{white-space:nowrap;font-style:normal;color:#fff;background:#1E7A78;padding:2px 20px 8px;border-radius:20px;box-shadow:0 6px 0 #145856}}
p{{text-wrap:balance;margin-top:26px;font-weight:400;font-size:42px;line-height:1.25;color:#DCE6F7}}
.shot{{position:absolute;top:500px;left:50%;transform:translateX(-50%);width:840px;border-radius:52px;
 overflow:hidden;box-shadow:0 30px 80px rgba(8,22,50,.55);border:10px solid #0F1F3D}}
.shot img{{display:block;width:100%}}
</style></head><body>
<svg class="deco" viewBox="0 0 1080 1920" fill="none" stroke="#fff" stroke-width="10" stroke-linecap="round" stroke-linejoin="round">
<path d="M80 1700V1450h140"/><path d="M200 1430l20 20-20 20"/><path d="M960 1820V1560"/><path d="M940 1580l20-20 20 20"/>
<path d="M20 1150h40v-200"/><path d="M40 970l20-20 20 20"/><path d="M1060 760h-40v220"/><path d="M1000 960l20 20 20-20"/>
</svg>
<div class="cap"><h1>{h}</h1><p>{s}</p></div>
<div class="shot"><img src="file://{img}"></div></body></html>"""
async def main():
    async with async_playwright() as pw:
        b = await pw.chromium.launch(executable_path=os.environ.get('CHROME','/usr/bin/google-chrome'))
        pg = await b.new_page(viewport={'width':1080,'height':1920})
        for i, sl in enumerate(slides, 1):
            img = REPO/'store/screenshots-raw'/lang/sl['img']
            html = TPL.format(dir='rtl' if rtl else 'ltr', font=FONT, cyr=CYR, h=sl['h'], s=sl['s'], img=img)
            f = TMP/f'{lang}-{i}.html'; f.write_text(html, encoding='utf-8')
            await pg.goto(f'file://{f}'); await pg.wait_for_timeout(300)
            bottom = await pg.evaluate("document.querySelector('.cap').getBoundingClientRect().bottom")
            if bottom > 480: print(f'UYARI {lang} {i}: başlık ekran görüntüsüne çok yakın ({bottom:.0f} px > 480)')
            d = OUT/lang; d.mkdir(parents=True, exist_ok=True)
            await pg.screenshot(path=str(d/(NAMES[i-1]+'.png')))
        await b.close()
asyncio.run(main())
