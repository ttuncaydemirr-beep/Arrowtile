#!/usr/bin/env bash
# GEÇİCİ (1.3.0 mağaza ham kareleri 01–06, 8 dil; birleştirmeden önce geri alınır). Debug APK + SHOT_PRESOLVE=30 gerekir.
# 1080x1920 (360x640 dp, 3x), temiz durum çubuğu, örnek ilerleme = tools/android/make-store-assets.py seed_state ile aynı.
set -u
PKG=com.arrowtile.puzzle; HERE="$(cd "$(dirname "$0")" && pwd)"; UI="python3 $HERE/ui.py"; ARB="$1"; FAILS=0
OUT="$PWD/store-raw"; W="$PWD/sw"; mkdir -p "$OUT" "$W"
log() { echo "SHOT: $*"; }
rx() { python3 -c "import json,re,sys;v=json.load(open(sys.argv[1],encoding='utf-8'))[sys.argv[2]];n=sys.argv[3];v=v.replace('{n}',n) if n else v;v=re.sub(r'\{[^}]*\}','PH',v);e=re.escape(v).replace('PH',r'[0-9]+');print((r'^\s*'+e+r'(\s|$|\s·)') if sys.argv[4]=='pre' else (r'^\s*'+e+r'\s*$'))" "$ARB/app_$1.arb" "$2" "${3:-}" "${4:-full}"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$W/c.xml" >/dev/null 2>&1 || echo '<hierarchy/>' > "$W/c.xml"; }
wait_for() { local i; for i in $(seq 1 "$2"); do dump; $UI has "$W/c.xml" "$1" && return 0; sleep 1; done; return 1; }
tap() { local xy; dump; xy=$($UI find "$W/c.xml" "$1") || return 1; adb shell input tap $xy; }
tap_last() { # aynı metinden birden çok varsa (ör. ar: takvim düğmesi = menü kartı) en sondakine (üstteki pencere) dokun
  local xy; dump; xy=$(python3 - "$W/c.xml" "$1" <<'PY'
import re,sys,xml.etree.ElementTree as ET
r=re.compile(sys.argv[2],re.M); last=None
for n in ET.parse(sys.argv[1]).getroot().iter('node'):
    v=(n.get('text') or '').strip() or (n.get('content-desc') or '').strip()
    m=re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",n.get('bounds',''))
    if v and r.search(v) and m:
        x1,y1,x2,y2=map(int,m.groups()); last=f"{(x1+x2)//2} {(y1+y2)//2}"
print(last or ''); sys.exit(0 if last else 1)
PY
) || return 1; adb shell input tap $xy; }
demo_bar() { # temiz durum çubuğu (her karede yeniden: ilk komut SystemUI hazır olmadan gidebiliyor)
  local c cmd; for c in "enter" "clock -e hhmm 1200" "battery -e level 100 -e plugged false" "network -e wifi show -e level 4 -e fully true -e mobile show -e datatype none -e airplane hide" "notifications -e visible false" "status -e volume hide -e bluetooth hide -e location hide -e alarm hide"; do
    set -- $c; cmd=$1; shift; adb shell am broadcast -a com.android.systemui.demo -e command $cmd "$@" >/dev/null; done; }
bar_ok() { # durum çubuğunun sağında Wi-Fi/sinyal/pil simgeleri var mı (koyu piksel sayısı; simgesiz ~800, yalnız Wi-Fi+pil ~1700, Wi-Fi+sinyal+pil ~2500). Ek paket yok: PNG'nin üst 90 satırı zlib ile çözülür
  python3 - "$1" <<'PY'
import sys, zlib, struct
d=open(sys.argv[1],'rb').read(); i=8; idat=b''; w=h=0; ct=6
while i < len(d):
    n,t=struct.unpack('>I4s',d[i:i+8]); c=d[i+8:i+8+n]; i+=12+n
    if t==b'IHDR': w,h,bd,ct=struct.unpack('>IIBB',c[:10])
    elif t==b'IDAT': idat+=c
    elif t==b'IEND': break
bpp={6:4,2:3}[ct]; stride=w*bpp; raw=zlib.decompressobj().decompress(idat, (stride+1)*90)
prev=bytearray(stride); cnt=0
for y in range(90):
    f=raw[y*(stride+1)]; line=bytearray(raw[y*(stride+1)+1:(y+1)*(stride+1)])
    for x in range(stride):
        a=line[x-bpp] if x>=bpp else 0; b=prev[x]; c=prev[x-bpp] if x>=bpp else 0
        if f==1: line[x]=(line[x]+a)&255
        elif f==2: line[x]=(line[x]+b)&255
        elif f==3: line[x]=(line[x]+((a+b)>>1))&255
        elif f==4:
            pa,pb,pc=abs(b-c),abs(a-c),abs(a+b-2*c); pr=a if pa<=pb and pa<=pc else (b if pb<=pc else c); line[x]=(line[x]+pr)&255
    for x in range(700,1080):
        if line[x*bpp]+line[x*bpp+1]+line[x*bpp+2] < 300: cnt+=1
    prev=line
print('SHOT:   durum çubuğu koyu piksel', cnt); sys.exit(0 if cnt>1500 else 1)
PY
}
shot() { # 1.3.0: durum çubuğu simgeleri bazen çıkmıyor → denetle, demo kipini sıfırlayıp en çok 5 kez yeniden çek
  local t; mkdir -p "$OUT/$1"; demo_bar; sleep "${3:-2}"
  for t in 1 2 3 4 5; do
    adb exec-out screencap -p > "$OUT/$1/$2"
    if bar_ok "$OUT/$1/$2"; then log "[$1] $2"; return 0; fi
    log "[$1] $2: durum çubuğu simgeleri yok, yeniden ($t)"
    adb shell am broadcast -a com.android.systemui.demo -e command exit >/dev/null; sleep 1; demo_bar; sleep 2
  done
  log "HATA[$1]: $2 durum çubuğu simgeleri gelmedi"; FAILS=$((FAILS+1)); }
find_node() { # $1 regex; harita sanal listesinde düğüm görünene dek kaydır: önce $2 yönünde, bulunmazsa ters yönde
  local i dir
  for dir in "$2" "$([ "$2" = down ] && echo up || echo down)"; do
    for i in $(seq 1 45); do dump; if $UI has "$W/c.xml" "$1"; then sleep 0.5; return 0; fi
      if [ "$dir" = down ]; then adb shell input swipe 540 1500 540 700 250; else adb shell input swipe 540 700 540 1500 250; fi; sleep 0.4; done
  done; return 1; }
seed() { # $1 dil, $2 sıradaki seviye (unlocked): örnek kaydı yazıp uygulamayı başlatır
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null; adb shell cmd locale set-app-locales $PKG --locales "$1"
  python3 - "$1" "$2" > "$W/prefs.xml" <<'PY'
import datetime,json,sys
from xml.sax.saxutils import escape
lang=sys.argv[1]; unl=int(sys.argv[2]); today=datetime.date.fromisoformat('2026-12-02');  # sabit tarih: tüm dillerde aynı günlük bulmaca
yday=today-datetime.timedelta(days=1)
pat=[3,2,3,3,2,1,3,3,2,3]; stars={str(i):pat[i%10] for i in range(1,unl)}
done={(today-datetime.timedelta(days=b)).isoformat():(3 if b%4 else 2) for b in range(1,41) if b not in (15,27)}
s={'lang':lang,'sound':True,'vibration':True,'coins':860,'freeHints':2,'stars':stars,'unlocked':unl,'themesOwned':['emaye','lokum','cini'],'theme':'emaye',
 'daily':{'lastDate':yday.isoformat(),'streakDay':3},'tutorialDone':[1,2,3],'chapterBonus':[c for c in (1,2,3) if c*20 < unl],'cbv':20,
 'ads':{'since':0,'lastAt':0,'adFree':True,'test':False},'appearance':'light','relaxed':False,'aim':False,'tips':['curve_tip','aim_suggest','zoom_tip'],
 'dp':{'done':done,'streak':12,'best':12,'last':yday.isoformat(),'trophies':28}}
print("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n"
 f'    <string name="flutter.arrowtile.save.v1">{escape(json.dumps(s,separators=(",",":")),{chr(34):"&quot;"})}</string>\n'
 f'    <string name="flutter.arrowtile.lang">{lang}</string>\n</map>')
PY
  adb push "$W/prefs.xml" /data/local/tmp/prefs.xml >/dev/null
  adb shell "run-as $PKG sh -c 'mkdir -p shared_prefs && cp /data/local/tmp/prefs.xml shared_prefs/FlutterSharedPreferences.xml'"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
}
# sabit tarih 2 Aralık 2026 12:00 (diğer dillerin günlük kareleriyle aynı bulmaca); emülatör google_apis → adb root
adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
adb shell settings put global auto_time 0; adb shell settings put global auto_time_zone 0
adb shell date 120212002026.00 || log "HATA: tarih ayarlanamadı"; log "cihaz tarihi: $(adb shell date)"
adb shell wm size 1080x1920; adb shell wm density 480; sleep 3
adb shell settings put global sysui_demo_allowed 1
for c in "enter" "clock -e hhmm 1200" "battery -e level 100 -e plugged false" "network -e wifi show -e level 4 -e fully true -e mobile show -e datatype none -e airplane hide" "notifications -e visible false" "status -e volume hide -e bluetooth hide -e location hide -e alarm hide"; do
  set -- $c; cmd=$1; shift; adb shell am broadcast -a com.android.systemui.demo -e command $cmd "$@" >/dev/null; done
for L in ${SHOT_LANGS:-tr en de ar es pt ru id}; do
  RX_CONT=$(rx $L menuContinue); RX_MAP=$(rx $L menuMap); RX_PAUSE=$(rx $L gamePause); RX_TOMAP=$(rx $L gameToMap)
  RX_L5=$(rx $L mapLevel 5 pre); RX_L60=$(rx $L mapLevel 60 pre); RX_MAPT=$(rx $L mapTitle); RX_DP=$(rx $L dpMenu); RX_DPPLAY=$(rx $L dpPlay)
  RX_C63=$(rx $L menuContinue 63); RX_C5=$(rx $L menuContinue 5); RX_C60=$(rx $L menuContinue 60)
  adb logcat -c
  # 01 menü, 04 harita, 05 takvim, 06 günlük tahta — sıradaki seviye 63
  seed $L 63
  wait_for "$RX_C63" 90 || { log "[$L] menü gelmedi, bir kez daha başlatılıyor"; seed $L 63; wait_for "$RX_C63" 120; } || { log "HATA[$L]: menü/örnek kayıt yok"; $UI texts "$W/c.xml" | head -10; FAILS=$((FAILS+1)); continue; }
  shot $L 01-menu.png 4
  if tap "$RX_MAP" && wait_for "$RX_MAPT" 20; then shot $L 04-harita.png 3; else log "HATA[$L]: harita"; FAILS=$((FAILS+1)); fi
  adb shell input keyevent KEYCODE_BACK; wait_for "$RX_C63" 15
  sleep 1; if tap "$RX_DP" && wait_for "$RX_DPPLAY" 15; then shot $L 05-gunluk-bulmaca.png 2; else log "HATA[$L]: takvim"; FAILS=$((FAILS+1)); fi
  sleep 1; if tap_last "$RX_DPPLAY" && wait_for "$RX_PAUSE" 30; then shot $L 06-gunluk-tahta.png 6; else log "HATA[$L]: günlük tahta"; FAILS=$((FAILS+1)); fi
  # 02 kolay seviye 5 — sıradaki seviye 5, "Devam" ile
  seed $L 5
  if wait_for "$RX_C5" 90 && tap "$RX_C5" && wait_for "$RX_PAUSE" 30; then shot $L 02-kolay-seviye.png 6; else log "HATA[$L]: seviye 5"; FAILS=$((FAILS+1)); fi
  # 03 aşırı zor seviye 60 — sıradaki seviye 60, "Devam" ile
  seed $L 60
  if wait_for "$RX_C60" 90 && tap "$RX_C60" && wait_for "$RX_PAUSE" 30; then shot $L 03-asiri-zor-seviye.png 8; else log "HATA[$L]: seviye 60"; FAILS=$((FAILS+1)); fi
  adb logcat -d | grep -o "SHOTMODE-PRESOLVE: [^\"]*" | sed "s/^/SHOT: [$L] /" | head -8
done
adb shell am broadcast -a com.android.systemui.demo -e command exit >/dev/null
for L in tr en de ar es pt ru id; do for f in "$OUT/$L"/*.png; do [ -s "$f" ] || continue; n=$(basename "$f")
  echo "RAWPNG-BEGIN $L/$n $(sha256sum "$f" | cut -c1-64)"; base64 -w 100 "$f"; echo "RAWPNG-END $L/$n"; done; done
log "bitti; hata=$FAILS"; [ "$FAILS" = "0" ]
