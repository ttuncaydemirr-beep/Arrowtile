#!/usr/bin/env bash
# GEÇİCİ (1.3.0 simge ekran görüntüleri; birleştirmeden önce geri alınır).
set -u
PKG=com.arrowtile.puzzle; HERE="$(cd "$(dirname "$0")" && pwd)"; ARB="$HERE/../../flutter/arrowtile/lib/l10n"
OUT="$PWD/icon-shots"; WORK="$PWD/icon-work"; mkdir -p "$OUT" "$WORK"; UI="python3 $HERE/ui.py"; FAILS=0
log() { echo "ICON: $*"; }
label() { python3 -c "import json,re,sys;v=json.load(open(sys.argv[1],encoding='utf-8'))[sys.argv[2]];v=re.sub(r'\{[^}]*\}','PH',v);print(r'^\s*'+re.escape(v).replace('PH',r'[0-9]+')+r'\s*$')" "$ARB/app_$1.arb" "$2"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$1" >/dev/null 2>&1 || echo '<hierarchy/>' > "$1"; }
wait_for() { local i; for i in $(seq 1 "$2"); do dump "$WORK/cur.xml"; $UI has "$WORK/cur.xml" "$1" && return 0; sleep 1; done; return 1; }
crop_icon() { # $1 = png, $2 = xml, $3 = çıktı: "Arrowtile" etiketinin üstündeki simgeyi kırp (2x büyüt)
  python3 - "$1" "$2" "$3" <<'PY' || true
import re,sys,xml.etree.ElementTree as ET
from PIL import Image
im=Image.open(sys.argv[1]); best=None
for n in ET.parse(sys.argv[2]).getroot().iter('node'):
    if (n.get('text') or n.get('content-desc') or '').strip()=='Arrowtile':
        m=re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",n.get('bounds','')); best=tuple(map(int,m.groups())); break
if not best: print('ICON: etiket bulunamadı'); sys.exit()
x1,y1,x2,y2=best; cx=(x1+x2)//2; h=y2-y1
box=(max(0,cx-150),max(0,y1-20),min(im.width,cx+150),min(im.height,y2+20)) if h>150 else (max(0,cx-150),max(0,y1-260),min(im.width,cx+150),y2+10)
im.crop(box).resize(((box[2]-box[0])*2,(box[3]-box[1])*2)).save(sys.argv[3]); print('ICON: kırpıldı',box)
PY
}
for L in tr en de ar; do
  RX_PLAY=$(label "$L" menuPlay)
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; adb shell cmd locale set-app-locales $PKG --locales "$L"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  if wait_for "$RX_PLAY" 90; then sleep 3; adb exec-out screencap -p > "$OUT/pixel-api35-$L-menu.png"; log "çekildi: pixel-api35-$L-menu.png"
  else log "HATA[$L]: menü yok"; FAILS=$((FAILS+1)); fi
done
# uygulama listesi (çekmece)
adb shell am force-stop $PKG; adb shell input keyevent KEYCODE_HOME; sleep 3
adb exec-out screencap -p > "$OUT/pixel-api35-ana-ekran.png"
adb shell input swipe 540 2100 540 500 300; sleep 3
dump "$WORK/drawer.xml"; adb exec-out screencap -p > "$OUT/pixel-api35-uygulama-listesi.png"
$UI has "$WORK/drawer.xml" '^Arrowtile$' && log "uygulama listesinde Arrowtile görüldü" || { log "UYARI: listede Arrowtile etiketi bulunamadı"; $UI texts "$WORK/drawer.xml" | head -30; }
crop_icon "$OUT/pixel-api35-uygulama-listesi.png" "$WORK/drawer.xml" "$OUT/pixel-api35-uygulama-listesi-yakin.png"
# temalı simge (Android 13+): Launcher3'te ayar anahtarı sürüme göre değişir; denenir, sonuç görüntüden anlaşılır
adb shell input keyevent KEYCODE_HOME; sleep 1
adb shell settings put secure theme_customization_overlay_packages '{"android.theme.customization.themed_icons":"1"}' 2>/dev/null || true
adb shell settings put secure themed_icons 1 2>/dev/null || true
adb shell cmd overlay enable com.android.launcher3.themedicons 2>/dev/null || true
adb shell am force-stop com.google.android.apps.nexuslauncher 2>/dev/null; adb shell am force-stop com.android.launcher3 2>/dev/null
sleep 4; adb shell input keyevent KEYCODE_HOME; sleep 3; adb shell input swipe 540 2100 540 500 300; sleep 3
dump "$WORK/drawer2.xml"; adb exec-out screencap -p > "$OUT/pixel-api35-uygulama-listesi-temali-deneme.png"
crop_icon "$OUT/pixel-api35-uygulama-listesi-temali-deneme.png" "$WORK/drawer2.xml" "$OUT/pixel-api35-uygulama-listesi-temali-deneme-yakin.png"
adb shell cmd package resolve-activity --brief -c android.intent.category.HOME | tail -1 | sed 's/^/ICON: başlatıcı = /'
log "bitti; hata=$FAILS"; [ "$FAILS" = "0" ]
