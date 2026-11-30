# Yeni simge — "Maskot ok" (sahip seçimi, 30 Kasım 2026)

Sarı-lacivert birleşimi sahibin isteğiyle kaldırıldı (eski kobalt simgede mavi zemin + sarı ok vardı). İki tur tasarımdan sahip **maskot oku** seçti:
turkuaz ışınsal zemin, krem tahta, tahtadan kıvrılarak fırlayan gözlü/gülen mercan ok, konfeti. Sarı/altın ve mavi/lacivert yok.

| Dosya | Ne |
|---|---|
| `icon-512.svg` | kaynak çizim (512x512, tam taşan kare) |
| `icon-512.png` | Play mağaza simgesi, 512x512, 32 bit (RGBA) — sahip Play Console'a elle yükler |

## Uygulamaya taşıma — yapıldı (Code, 1.3.0, dal `claude/simge-1-3-0`)
- `game/assets/icon.svg` = bu çizim, katmanlara ayrılmış (`<g id="bg">` turkuaz zemin + ışınlar, `<g id="fg">` tahta + oklar + maskot + konfeti).
  Web önizlemesindeki logo ve sekme simgesi de bu dosya (yalnız görsel).
- `tools/android/make-icons.py` (çizim: `tools/android/render-svg.js`, Node Playwright) → `mipmap-*`: adaptive arka plan / ön plan / tek renk
  + eski tip (API 24–25); `store/play-icon-512.png` (bu klasördeki `icon-512.png` ile piksel piksel aynı); menü logosu
  `flutter/arrowtile/assets/images/icon.png`; `game/assets/icon-512.png`.
- Ön plan ölçeği **0,72** (ölçüm: tahta + maskotu çevreleyen en küçük daire merkezi (260, 276), r ≈ 227 → r ≈ 163; 66 dp güvenli daire
  r ≈ 156, 72 dp daire maskesi r ≈ 171). İlk tahmindeki %88, daire maskesinde tahta köşelerini keserdi.
- **Temalı simge (Android 13+) yeni çizildi:** tahta çerçevesi + maskot ok silueti, gözler ve gülümseme oyuk, göz bebekleri dolu; yalnız alfa.
- `onizleme.png`: daire, yuvarlak kare, damla, temalı açık/koyu, eski tip ve 48 px (açık/koyu zemin). Sohbet kontrol edecek.
- Renkler `design/colors.json` → `icon` grubu; `tools/check-icon-colors.js` (CI) yalnız bu renklere izin verir ve sarı/altın ile laciverti yasaklar.
- **Mağaza 06-menu ham görüntüsü yeniden çekilmedi:** web önizlemesinin menüsünde artık Faz B düğmeleri (Sıralama, Davet et) var, uygulamada
  henüz yok → mağazada yanıltıcı olur. Yeni ham menü görüntüsü 1.3.0 uygulamasından (emülatör/telefon) alınmalı (Sohbet).
- Gerçek telefonda denenmedi.
