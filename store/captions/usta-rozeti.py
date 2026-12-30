"""Seviye 60 ham karesindeki zorluk rozetini 1.4.4+ adıyla (Usta / Expert ...) yeniden çizer. Uygulamadaki TierBadge ile aynı:
yazı 12 dp Bold beyaz, yatay pay 9 dp, dikey 2 dp, zemin #7A1420 (ham kareler 3x). Tek seferlik; yazı uygulamanın ARB dosyasındaki diffExtreme ile aynı."""
import asyncio, os, pathlib
from playwright.async_api import async_playwright
from PIL import Image
R = pathlib.Path(__file__).resolve().parents[2]
F = R/'flutter/arrowtile/assets/fonts'
T = {'tr':'Usta','en':'Expert','de':'Experte','ar':'خبير','es':'Experto','pt':'Especialista','ru':'Эксперт','id':'Ahli'}
async def main():
    async with async_playwright() as pw:
        b = await pw.chromium.launch(executable_path=os.environ.get('CHROME','/usr/bin/google-chrome'))
        pg = await b.new_page(viewport={'width':1080,'height':90})
        for l, t in T.items():
            p = R/'store/screenshots-raw'/l/'03-asiri-zor-seviye.png'
            h = {'ar':68,'ru':65}.get(l, 62)
            html = f"""<meta charset=utf-8><style>@font-face{{font-family:R;src:url('file://{F}/ReadexPro-Bold.ttf')}}@font-face{{font-family:O;src:url('file://{F}/OnestCyrillic-Bold.ttf')}}
*{{margin:0}}body{{background:rgb(239,234,226);width:1080px;height:90px}}div{{position:absolute;top:2px;left:50%;transform:translateX(-50%);height:{h}px;line-height:{h}px;padding:0 27px;border-radius:99px;background:rgb(122,20,32);color:#fff;font:36px R,O;line-height:{h}px;white-space:nowrap}}</style><div dir="{'rtl' if l=='ar' else 'ltr'}">{t}</div>"""
            f = pathlib.Path('/tmp/rozet.html'); f.write_text(html, encoding='utf-8')
            await pg.goto(f'file://{f}'); await pg.evaluate('document.fonts.ready'); await pg.wait_for_timeout(150)
            await pg.screenshot(path='/tmp/rozet.png')
            im = Image.open(p).convert('RGB')
            im.paste(Image.open('/tmp/rozet.png').convert('RGB').crop((300,0,780,75)), (300,310))
            im.save(p, optimize=True)
        await b.close()
asyncio.run(main())
