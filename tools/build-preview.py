"""Web önizlemesini tek HTML dosyasında toplar (yalnız önizleme; uygulamaya girmez). Kullanım: python3 tools/build-preview.py <çıktı.html>"""
import base64, re, sys
from pathlib import Path
G = Path(__file__).resolve().parent.parent / 'game'
h = (G / 'index.html').read_text()
uri = lambda p, m: f'data:{m};base64,' + base64.b64encode((G / p).read_bytes()).decode()
h = re.sub(r'<meta http-equiv="Content-Security-Policy"[^>]*>\n', '', h)
css = re.sub(r'url\(["\']?\.\./assets/fonts/ReadexPro-VF\.ttf["\']?\)', lambda m: f"url({uri('assets/fonts/ReadexPro-VF.ttf', 'font/ttf')})", (G / 'css/style.css').read_text())
h = h.replace('<link rel="stylesheet" href="css/style.css">', '<style>' + css + '</style>').replace('assets/icon.svg', uri('assets/icon.svg', 'image/svg+xml'))
h = h.replace('viewport-fit=cover', '').replace(', "', '"')
h = h.replace('<title>Arrowtile</title>', '<title>Arrowtile yol göstergesi önizlemesi</title>\n<meta name="claude:search" content="Arrowtile ok bulmacasının oynanabilir web önizlemesi. Mağazadaki 600 jetonluk Yol Göstergesi, bedava deneme ve satın alma denenir.">')
# Önizleme başlangıcı: Türkçe, 700 jeton, ilk 40 seviye açık, "Önce seç" açık, 3 bedava deneme
seed = """<script>try{if(localStorage.getItem('yol-onizleme')!=='2'){localStorage.setItem('yol-onizleme','2');localStorage.setItem(PKEY,JSON.stringify({lang:'tr',coins:700,unlocked:40,tutorialDone:[1,2,3],aim:true,aimPath:false,aimTrial:[],cbv:20,chapterBonus:[]}))}}catch(e){}</script>\n"""
key = re.search(r"\bKEY = '([^']+)'", (G / 'js/storage.js').read_text()).group(1)
h = h.replace('<script src="js/i18n.js">', seed.replace('PKEY', repr(key)) + '<script src="js/i18n.js">')
h = re.sub(r'<script src="(js/[^"]+)"></script>', lambda m: '<script>\n' + (G / m[1]).read_text().replace('</script', '<\\/script') + '\n</script>', h)
Path(sys.argv[1]).write_text(h)
print(len(h), 'kalan dış bağlantı:', re.findall(r'(?:src|href)="(?!data:|#|https?:)[^"]+"', h)[:5])
