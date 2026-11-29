# Yeni simge — "Maskot ok" (sahip seçimi, 30 Kasım 2026)

Sarı-lacivert birleşimi sahibin isteğiyle kaldırıldı (eski kobalt simgede mavi zemin + sarı ok vardı). İki tur tasarımdan sahip **maskot oku** seçti:
turkuaz ışınsal zemin, krem tahta, tahtadan kıvrılarak fırlayan gözlü/gülen mercan ok, konfeti. Sarı/altın ve mavi/lacivert yok.

| Dosya | Ne |
|---|---|
| `icon-512.svg` | kaynak çizim (512x512, tam taşan kare) |
| `icon-512.png` | Play mağaza simgesi, 512x512, 32 bit (RGBA) — sahip Play Console'a elle yükler |

## Uygulamaya taşıma (Code, 1.3.0)
- `game/assets/icon.svg` ve `tools/android/make-icons.py` bu çizime göre: adaptive arka plan (turkuaz ışınsal zemin + ışınlar) / ön plan
  (tahta + maskot + konfeti; 66 dp güvenli dairede — ok ucu şu an güvenli alanın biraz dışında, ön plan ~%88'e küçültülmeli) / monochrome
  (Android 13+ temalı simge: tahta + ok silueti, tek renk).
- `store/play-icon-512.png` bu dosyayla değiştirilir; menüdeki logo (`AppLogo`) yeni simgeyi gösterir.
- Mağaza ekran görüntüleri yeni simgeyle yeniden üretilir (06-menu): ham ekran → `store/captions/build.py`.
- Simge küçük boyutta (48 px) açık/koyu zeminde Sohbet'te kontrol edildi; gerçek telefonda denenmedi.
