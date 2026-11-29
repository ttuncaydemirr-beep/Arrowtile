#!/usr/bin/env bash
# 1.3.0 iş (1) — API 35 emülatörde (uzun kesik / tall cutout) uçtan uca ekran görüntüleri. GEÇİCİ: yalnız dalda, main'e birleştirilmez.
# Her dil için: kayıt temizlenir → uygulama dili ayarlanır → menü / harita / oyun ekranı çekilir + dokunulabilir öğe ↔ sistem çubuğu
# çakışması ve çubuk arkası renk denetimi günlüğe yazılır. Çıktı: edge-shots/pixel-api35-<dil>-<ekran>.png
set -u
PKG=com.arrowtile.puzzle
HERE="$(cd "$(dirname "$0")" && pwd)"
ARB="$HERE/../../flutter/arrowtile/lib/l10n"
OUT="$PWD/edge-shots"; WORK="$PWD/edge-work"
mkdir -p "$OUT" "$WORK"
UI="python3 $HERE/ui.py"; EC="python3 $HERE/edge_check.py"
FAILS=0

log() { echo "EDGE: $*"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$1" >/dev/null 2>&1 || echo '<hierarchy/>' > "$1"; }
wait_for() { # <regex> <sn>
  local i; for i in $(seq 1 "$2"); do dump "$WORK/cur.xml"; $UI has "$WORK/cur.xml" "$1" && return 0; sleep 1; done; return 1
}
tap() { local xy; xy=$($UI find "$WORK/cur.xml" "$1") || return 1; adb shell input tap $xy; }
shoot() { # <dil> <ekran>
  local f="pixel-api35-$1-$2"
  sleep 2
  dump "$WORK/$f.xml"
  adb exec-out screencap -p > "$OUT/$f.png" 2>/dev/null || true
  adb exec-out screencap > "$WORK/$f.raw" 2>/dev/null || true
  adb shell dumpsys window > "$WORK/$f-window.txt" 2>/dev/null || true
  $EC bars "$WORK/$f-window.txt" > "$WORK/$f-bars.txt" || true
  $EC check "$WORK/$f.xml" "$WORK/$f.raw" "$WORK/$f-bars.txt" "$1-$2" || true
  log "çekildi: $f.png"
}

log "cihaz: API $(adb shell getprop ro.build.version.sdk | tr -d '\r'), $(adb shell wm size | tr -d '\r'), $(adb shell wm density | tr -d '\r')"
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.tall || log "UYARI: tall cutout katmanı açılamadı"
sleep 5
adb shell cmd overlay list | grep -i cutout || true
adb shell dumpsys window | grep -iE "cutout|InsetsSource.*type=(statusBars|navigationBars|displayCutout)" | head -20 || true

for L in tr en de ar; do
  log "===== dil: $L"
  RX_PLAY=$($EC label "$ARB/app_$L.arb" menuPlay)
  RX_MAP=$($EC label "$ARB/app_$L.arb" menuMap)
  RX_MAPT=$($EC label "$ARB/app_$L.arb" mapTitle)
  RX_PAUSE=$($EC label "$ARB/app_$L.arb" gamePause)
  adb shell am force-stop $PKG
  adb shell pm clear $PKG >/dev/null
  adb shell cmd locale set-app-locales $PKG --locales "$L" || log "UYARI: uygulama dili ayarlanamadı"
  adb shell cmd locale get-app-locales $PKG || true
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  if ! wait_for "$RX_PLAY" 90; then
    log "HATA[$L]: menüde '$RX_PLAY' görünmedi; ekrandaki etiketler:"; $UI texts "$WORK/cur.xml" | head -30
    adb exec-out screencap -p > "$OUT/pixel-api35-$L-HATA.png" 2>/dev/null || true
    FAILS=$((FAILS+1)); continue
  fi
  sleep 3; shoot "$L" menu
  dump "$WORK/cur.xml"
  if tap "$RX_MAP" && wait_for "$RX_MAPT" 20; then
    shoot "$L" map
    adb shell input keyevent KEYCODE_BACK
    wait_for "$RX_PLAY" 20 || log "UYARI[$L]: haritadan geri dönünce menü görünmedi"
  else
    log "HATA[$L]: harita açılamadı"; FAILS=$((FAILS+1))
  fi
  dump "$WORK/cur.xml"
  if tap "$RX_PLAY" && wait_for "$RX_PAUSE" 30; then
    sleep 2; shoot "$L" game
  else
    log "HATA[$L]: oyun ekranı açılamadı"; $UI texts "$WORK/cur.xml" | head -30; FAILS=$((FAILS+1))
  fi
done

adb logcat -d -v brief > "$WORK/logcat.txt" 2>/dev/null || true
if grep -q "FATAL EXCEPTION" "$WORK/logcat.txt" && grep -q "Process: $PKG" "$WORK/logcat.txt"; then log "HATA: uygulama çöktü"; FAILS=$((FAILS+1)); fi
ls -la "$OUT"
log "bitti; hata sayısı=$FAILS"
[ "$FAILS" = "0" ]
