#!/usr/bin/env bash
# GEÇİCİ (1.3.0 diller: önce/sonra + mağaza ham menü; birleştirmeden önce geri alınır).
# Kullanım: lang-shots.sh shots <once|sonra> <arb klasörü> "<diller>"   |   lang-shots.sh store <arb klasörü>
set -u
PKG=com.arrowtile.puzzle; HERE="$(cd "$(dirname "$0")" && pwd)"; UI="python3 $HERE/ui.py"; FAILS=0
log() { echo "LANG: $*"; }
label() { python3 -c "import json,re,sys;v=json.load(open(sys.argv[1],encoding='utf-8'))[sys.argv[2]];v=re.sub(r'\{[^}]*\}','PH',v);print(r'^\s*'+re.escape(v).replace('PH',r'[0-9]+')+r'\s*$')" "$1/app_$2.arb" "$3"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$1" >/dev/null 2>&1 || echo '<hierarchy/>' > "$1"; }
wait_for() { local i; for i in $(seq 1 "$3"); do dump "$1"; $UI has "$1" "$2" && return 0; sleep 1; done; return 1; }
tap() { local xy; dump "$1"; xy=$($UI find "$1" "$2") || return 1; adb shell input tap $xy; }

if [ "$1" = shots ]; then
  MODE="$2"; ARB="$3"; LANGS="$4"; OUT="$PWD/lang-shots"; W="$PWD/lw-$MODE"; mkdir -p "$OUT" "$W"
  for L in $LANGS; do
    RX_PLAY=$(label "$ARB" "$L" menuPlay); RX_SET=$(label "$ARB" "$L" menuSettings); RX_LANG=$(label "$ARB" "$L" settingsLanguage)
    RX_MAP=$(label "$ARB" "$L" menuMap); RX_MAPT=$(label "$ARB" "$L" mapTitle)
    adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; adb shell cmd locale set-app-locales $PKG --locales "$L"
    adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
    wait_for "$W/c.xml" "$RX_PLAY" 90 || { log "HATA[$MODE/$L]: menü yok (bu dil bu sürümde yok olabilir)"; $UI texts "$W/c.xml" | head -8; FAILS=$((FAILS+1)); continue; }
    sleep 2; adb exec-out screencap -p > "$OUT/pixel-api35-$L-$MODE-menu.png"
    if tap "$W/c.xml" "$RX_MAP" && wait_for "$W/c.xml" "$RX_MAPT" 20; then sleep 2; adb exec-out screencap -p > "$OUT/pixel-api35-$L-$MODE-harita.png"; adb shell input keyevent KEYCODE_BACK; sleep 1; fi
    wait_for "$W/c.xml" "$RX_PLAY" 10
    tap "$W/c.xml" "$RX_SET" || { log "HATA[$MODE/$L]: Ayarlar yok"; FAILS=$((FAILS+1)); continue; }
    sleep 2; for i in $(seq 1 12); do dump "$W/c.xml"; xy=$($UI find "$W/c.xml" "$RX_LANG") && { y=${xy#* }; [ "$y" -lt 700 ] && break; }; adb shell input swipe 540 1600 540 1250 300; sleep 0.5; done
    sleep 1; adb exec-out screencap -p > "$OUT/pixel-api35-$L-$MODE-ayarlar-dil.png"
    dump "$W/set-$L.xml"; n=$(python3 -c "import sys,re;t=open(sys.argv[1],encoding='utf-8').read();print(sum(1 for e in ['Türkçe','English','Deutsch','العربية','Español','Português','Русский','Bahasa Indonesia'] if e in t))" "$W/set-$L.xml")
    log "[$MODE/$L] menü, harita, ayarlar çekildi; dil seçicide görünen dil adı: $n"
  done
  adb logcat -d -v brief > "$W/logcat.txt" 2>/dev/null || true
  if grep -q "FATAL EXCEPTION" "$W/logcat.txt" && grep -q "Process: $PKG" "$W/logcat.txt"; then log "HATA: çökme ($MODE)"; FAILS=$((FAILS+1)); fi
  log "bitti ($MODE); hata=$FAILS"; [ "$FAILS" = "0" ]; exit $?
fi

# ---- mağaza ham menü: 1080x1920 (360x640 dp, 3x), temiz durum çubuğu, örnek ilerleme (web betiğiyle aynı örnek kayıt)
ARB="$2"; OUT="$PWD/store-raw"; W="$PWD/lw-store"; mkdir -p "$OUT" "$W"
adb shell wm size 1080x1920; adb shell wm density 480; sleep 3
adb shell settings put global sysui_demo_allowed 1
adb shell am broadcast -a com.android.systemui.demo -e command enter >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 1200 >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command battery -e level 100 -e plugged false >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command network -e wifi show -e level 4 -e mobile hide >/dev/null
adb shell am broadcast -a com.android.systemui.demo -e command notifications -e visible false >/dev/null
for L in tr en de ar es pt ru id; do
  RX_PLAY=$(label "$ARB" "$L" menuContinue)
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; adb shell cmd locale set-app-locales $PKG --locales "$L"
  python3 - "$L" > "$W/prefs.xml" <<'PY'
import datetime,json,sys
from xml.sax.saxutils import escape
lang=sys.argv[1]; today=datetime.date.today(); yday=today-datetime.timedelta(days=1)
pat=[3,2,3,3,2,1,3,3,2,3]; stars={str(i):pat[i%10] for i in range(1,63)}
done={(today-datetime.timedelta(days=b)).isoformat():(3 if b%4 else 2) for b in range(1,41) if b not in (15,27)}
s={'lang':lang,'sound':True,'vibration':True,'coins':860,'freeHints':2,'stars':stars,'unlocked':63,'themesOwned':['emaye','lokum','cini'],'theme':'emaye',
 'daily':{'lastDate':yday.isoformat(),'streakDay':3},'tutorialDone':[1,2,3],'chapterBonus':[1,2,3],'cbv':20,
 'ads':{'since':0,'lastAt':0,'adFree':True,'test':False},'appearance':'light','relaxed':False,'aim':False,'tips':['curve_tip','aim_suggest','zoom_tip'],
 'dp':{'done':done,'streak':12,'best':12,'last':yday.isoformat(),'trophies':28}}
print("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n"
 f'    <string name="flutter.arrowtile.save.v1">{escape(json.dumps(s,separators=(",",":")),{chr(34):"&quot;"})}</string>\n'
 f'    <string name="flutter.arrowtile.lang">{lang}</string>\n</map>')
PY
  adb push "$W/prefs.xml" /data/local/tmp/prefs.xml >/dev/null
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && cp /data/local/tmp/prefs.xml shared_prefs/FlutterSharedPreferences.xml'" || log "UYARI: kayıt yazılamadı"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  if wait_for "$W/c.xml" "$RX_PLAY" 90; then sleep 4; mkdir -p "$OUT/$L"; adb exec-out screencap -p > "$OUT/$L/01-menu.png"; log "[$L] mağaza ham menü çekildi"
  else log "HATA[$L]: 'Devam' görünmedi (örnek kayıt yüklenmedi?)"; $UI texts "$W/c.xml" | head -10; FAILS=$((FAILS+1)); fi
done
adb shell am broadcast -a com.android.systemui.demo -e command exit >/dev/null
# günlüğe base64 (oturum artifact indiremediği için; görüntüler gizli değil)
for L in tr en de ar es pt ru id; do f="$OUT/$L/01-menu.png"; [ -s "$f" ] || continue
  echo "RAWPNG-BEGIN $L $(sha256sum "$f" | cut -c1-64)"; base64 -w 100 "$f"; echo "RAWPNG-END $L"; done
log "bitti (store); hata=$FAILS"; [ "$FAILS" = "0" ]
