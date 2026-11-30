#!/usr/bin/env bash
# GEÇİCİ (1.3.0 küçük görsel düzeltmeler önce/sonra; birleştirmeden önce geri alınır). Kullanım: visual-shots.sh <once|sonra> <arb klasörü>
set -u
MODE="$1"; ARB="$2"; PKG=com.arrowtile.puzzle
HERE="$(cd "$(dirname "$0")" && pwd)"; OUT="$PWD/visual-shots"; WORK="$PWD/visual-work-$MODE"; mkdir -p "$OUT" "$WORK"
UI="python3 $HERE/ui.py"; FAILS=0
log() { echo "VIS[$MODE]: $*"; }
label() { python3 - "$ARB/app_$1.arb" "$2" <<'PY'
import json,re,sys
v=json.load(open(sys.argv[1],encoding='utf-8'))[sys.argv[2]]
v=re.sub(r"\{[^}]*\}","PH",v); print(r"^\s*"+re.escape(v).replace("PH",r"[0-9]+")+r"\s*$")
PY
}
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$1" >/dev/null 2>&1 || echo '<hierarchy/>' > "$1"; }
wait_for() { local i; for i in $(seq 1 "$2"); do dump "$WORK/cur.xml"; $UI has "$WORK/cur.xml" "$1" && return 0; sleep 1; done; return 1; }
tap() { local xy; dump "$WORK/cur.xml"; xy=$($UI find "$WORK/cur.xml" "$1") || return 1; adb shell input tap $xy; }
shot() { sleep 2; adb exec-out screencap -p > "$OUT/pixel-api35-$1-$MODE-$2.png" 2>/dev/null || true; log "çekildi: pixel-api35-$1-$MODE-$2.png"; }
for L in tr en de ar; do
  log "===== dil: $L"
  RX_PLAY=$(label "$L" menuPlay); RX_MAP=$(label "$L" menuMap); RX_MAPT=$(label "$L" mapTitle); RX_PAUSE=$(label "$L" gamePause); RX_TUT=$(label "$L" tutTap)
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null
  adb shell cmd locale set-app-locales $PKG --locales "$L"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  wait_for "$RX_PLAY" 90 || { log "HATA[$L]: menü yok"; FAILS=$((FAILS+1)); continue; }
  sleep 2
  if tap "$RX_MAP" && wait_for "$RX_MAPT" 20; then
    shot "$L" harita
    dump "$WORK/map.xml"; python3 - "$WORK/map.xml" "$RX_MAPT" "$L" <<'PY' || true
import re,sys,xml.etree.ElementTree as ET
r=re.compile(sys.argv[2],re.M)
for n in ET.parse(sys.argv[1]).getroot().iter('node'):
    v=(n.get('text') or '')+(n.get('content-desc') or '')
    if r.search(v):
        m=re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]",n.get('bounds','')); print(f"VIS: [{sys.argv[3]}] harita başlığı kutusu {n.get('bounds')} yükseklik={int(m[4])-int(m[2])}px"); break
PY
    adb shell input keyevent KEYCODE_BACK; sleep 1
    # sonra: geri → çıkış penceresi değil, menüye döner (haritadan geri)
    wait_for "$RX_PLAY" 10 || adb shell input keyevent KEYCODE_BACK
  else log "HATA[$L]: harita açılmadı"; FAILS=$((FAILS+1)); fi
  wait_for "$RX_PLAY" 10
  if tap "$RX_PLAY" && wait_for "$RX_PAUSE" 30; then
    wait_for "$RX_TUT" 5 && log "[$L] öğretici kutusu açık" || log "UYARI[$L]: öğretici kutusu görülmedi"
    shot "$L" oyun-ogretici
  else log "HATA[$L]: oyun açılmadı"; FAILS=$((FAILS+1)); fi
done
log "bitti; hata=$FAILS"; [ "$FAILS" = "0" ]
