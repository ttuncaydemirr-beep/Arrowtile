# Oyuncu geri bildirimleri — inceleme (29 Aralık 2026)

Durum: yalnız inceleme. Oyun kodu değişmedi; hiçbir madde CEO onayı olmadan uygulanmaz.

## 1. Mağaza anlaşılırlığı (öneri: yap)
- Temalar yalnız ok renklerini değiştirir, avantaj vermez; kartta bu yazmıyor.
- Ayarlar'da ok rengi "Tek renk" ise alınan temanın renkleri tahtada görünmez (`board_painter.dart:473`); mağaza uyarmıyor.
- İpucu kartı "50 jeton" gösteriyor ama orada satın alınamıyor; 50 jeton oyunda kullanınca düşüyor.
- Onay penceresi ne alındığını, yetersiz jeton uyarısı kaç jeton eksik olduğunu söylemiyor.
- "Reklamları kaldır" kartı isteğe bağlı ödüllü reklamların kaldığını söylemiyor.
- Yapılacak: sekme altı tek satır açıklama, tema başına kısa açıklama, "Tek renk" uyarısı, yeni onay/eksik jeton metni, ipucu ve jeton kartı metinleri, 8 dil.

## 2. Başlık yazımı (öneri: tr, en, id)
- Liste: `44-baslik-yazimi-onerisi.json` (tr 92, en 83, id 78 anahtar).
- de, es, pt, ru: dil kuralı gereği değişmez. ar: büyük harf yok.
- `check-arb.js` kaynakları da güncellenmeli: `game/js/i18n.js`, docs/31, 41, 42, 43 JSON'ları. `export-arb.js` ÇALIŞTIRILMAZ.
- Birebir metin arayan testler: `haptic_test`, `ad_transition_test`, `lifecycle_test`.

## 3. "Önce seç, sonra fırlat" jetonlu (öneri: yalnız yol gösterimi, 600 jeton, bir kez)
- İki dokunuşla onay bedava kalır (yanlış dokunma koruması); yolu ve çarpılacak engeli gösterme jetonlu olur.
- 3 seviye bedava deneme. Güncelleme anında ayarı açık olanlarda bedava kalır; kayıt silinmez.
- Yeni kayıt alanları: `aimPath`, `aimTrial`; `aimPath` yoksa ve `aim` açıksa sahip sayılır.

## 4. Seviye ölçümü
- `level` ve `chapter` sayı gönderildiği için Analytics boyutunda "(not set)"; `tier` (metin) dolu.
- Öneri: seviye numarasını ayrıca metin parametresi olarak göndermek.
