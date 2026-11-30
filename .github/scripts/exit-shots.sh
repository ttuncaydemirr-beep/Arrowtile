#!/usr/bin/env bash
# GEÇİCİ (1.3.0 çıkış düzenlemesi önce/sonra ekran görüntüleri; birleştirmeden önce geri alınır).
# Kullanım: exit-shots.sh <once|sonra> <arb klasörü>
# Her dil için: kayıt temizlenir → dil ayarlanır → menüde GERİ → ekran (once: uygulama kapanır; sonra: onay penceresi) →
# Ayarlar'ın en altı → (sonra) "Oyundan çık" → pencere → "Çık" → uygulama kapandı mı?
set -u
MODE="$1"; ARB="$2"
PKG=com.arrowtile.puzzle
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$PWD/exit-shots"; WORK="$PWD/exit-work-$MODE"; mkdir -p "$OUT" "$WORK"
UI="python3 $HERE/ui.py"
FAILS=0
log() { echo "EXIT[$MODE]: $*"; }
label() { python3 - "$ARB/app_$1.arb" "$2" <<'PY'
import json,re,sys
v=json.load(open(sys.argv[1],encoding='utf-8')).get(sys.argv[2])
if v is None: print('^$NOPE^'); sys.exit()
v=re.sub(r"\{[^}]*\}","PH",v); print(r"^\s*"+re.escape(v).replace("PH",r"[0-9]+")+r"\s*$")
PY
}
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true; adb pull /sdcard/ui.xml "$1" >/dev/null 2>&1 || echo '<hierarchy/>' > "$1"; }
wait_for() { local i; for i in $(seq 1 "$2"); do dump "$WORK/cur.xml"; $UI has "$WORK/cur.xml" "$1" && return 0; sleep 1; done; return 1; }
tap() { local xy; dump "$WORK/cur.xml"; xy=$($UI find "$WORK/cur.xml" "$1") || return 1; adb shell input tap $xy; }
shot() { sleep 1; adb exec-out screencap -p > "$OUT/pixel-api35-$1-$MODE-$2.png" 2>/dev/null || true; log "çekildi: pixel-api35-$1-$MODE-$2.png"; }
alive() { [ -n "$(adb shell pidof $PKG | tr -d '\r')" ] && adb shell dumpsys activity activities | grep -q "topResumedActivity.*$PKG"; }

for L in tr en de ar; do
  log "===== dil: $L"
  RX_PLAY=$(label "$L" menuPlay); RX_SET=$(label "$L" menuSettings); RX_RESET=$(label "$L" settingsReset)
  RX_EXIT=$(label "$L" settingsExit); RX_TITLE=$(label "$L" exitTitle); RX_YES=$(label "$L" exitYes)
  adb shell am force-stop $PKG; adb shell pm clear $PKG >/dev/null
  adb shell cmd locale set-app-locales $PKG --locales "$L"
  adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  wait_for "$RX_PLAY" 90 || { log "HATA[$L]: menü yok"; FAILS=$((FAILS+1)); continue; }
  sleep 3
  # 1) menüde geri
  adb shell input keyevent KEYCODE_BACK; sleep 2
  shot "$L" menu-geri
  if [ "$MODE" = "sonra" ]; then
    if wait_for "$RX_TITLE" 5; then log "[$L] geri → onay penceresi açıldı"; else log "HATA[$L]: geri sonrası pencere yok"; FAILS=$((FAILS+1)); fi
    alive && log "[$L] uygulama açık (doğru)" || { log "HATA[$L]: uygulama kapandı"; FAILS=$((FAILS+1)); }
    adb shell input keyevent KEYCODE_BACK; sleep 1   # pencereyi kapat
    wait_for "$RX_PLAY" 5 || { log "HATA[$L]: pencere kapanınca menü yok"; FAILS=$((FAILS+1)); }
  else
    alive && log "[$L] (önce) uygulama açık kaldı" || log "[$L] (önce) geri → uygulama kapandı (beklenen eski davranış)"
    adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
    wait_for "$RX_PLAY" 30 || { log "HATA[$L]: yeniden açılmadı"; FAILS=$((FAILS+1)); continue; }
  fi
  # 2) Ayarlar'ın en altı
  tap "$RX_SET" || { log "HATA[$L]: Ayarlar düğmesi yok"; FAILS=$((FAILS+1)); continue; }
  wait_for "$RX_RESET" 3 || true
  for i in 1 2 3 4 5 6; do adb shell input swipe 540 1900 540 500 250; sleep 0.4; done
  sleep 1; shot "$L" ayarlar-alt
  if [ "$MODE" = "sonra" ]; then
    tap "$RX_EXIT" || { log "HATA[$L]: 'Oyundan çık' yok"; FAILS=$((FAILS+1)); continue; }
    wait_for "$RX_TITLE" 5 && shot "$L" ayarlar-pencere || { log "HATA[$L]: Ayarlar'dan pencere açılmadı"; FAILS=$((FAILS+1)); }
    tap "$RX_YES" || { log "HATA[$L]: 'Çık' düğmesi yok"; FAILS=$((FAILS+1)); }
    sleep 3
    if alive; then log "HATA[$L]: 'Çık' sonrası uygulama hâlâ önde"; FAILS=$((FAILS+1)); else log "[$L] 'Çık' → uygulama kapandı"; fi
    shot "$L" cikis-sonrasi
  fi
done
adb logcat -d -v brief > "$WORK/logcat.txt" 2>/dev/null || true
if grep -q "FATAL EXCEPTION" "$WORK/logcat.txt" && grep -q "Process: $PKG" "$WORK/logcat.txt"; then log "HATA: çökme"; FAILS=$((FAILS+1)); fi
grep -iE "interstitial|AdActivity" "$WORK/logcat.txt" | grep -i "$PKG\|AdActivity" | head -5 && log "UYARI: günlükte reklam etkinliği satırı var (yukarıda)" || log "günlükte reklam etkinliği yok"
log "bitti; hata=$FAILS"
[ "$FAILS" = "0" ]
