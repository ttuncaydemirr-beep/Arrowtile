# Faz B — Sıralama (Google Play Games) ve arkadaş daveti

Durum: **web önizlemesi sahip onaylı (30 Kasım 2026)**, `game/` (dal `sohbet/fazb-onizleme`). Flutter'a taşıma: Code, Ocak 2027, 1.3.0'dan sonra.
Kaynak kararlar: docs/17 (09.11.2026) + bu belgedeki 30.11.2026 kararları.

## 1. Sahip kararları

| # | Karar | Tarih |
|---|---|---|
| 1 | Sıralama altyapısı Google Play Games Services lider tabloları (kendi sunucumuz yok). Giriş isteğe bağlı; oyun internetsiz oynanmaya devam eder. | 09.11 |
| 2 | Puan = kademe tabanı × yıldız (1–3). Taban: Kolay 100, Orta 150, Zor 200, Aşırı zor 300 (`Store.tierOfLevel`). | 09.11 |
| 3 | Varsayılan görünüm **Bu hafta** (pazar gecesi sıfırlanır); **Tüm zamanlar** görünümü de var; ayrı sekme **En yüksek seviye**. | 09.11 |
| 4 | Davet yalnızca WhatsApp (yoksa genel paylaşım sayfası), **ödülsüz**, mağaza bağlantılı. | 09.11 |
| 5 | Ana menüde **Sıralama** + **Davet et** düğmeleri (Harita/Mağaza'nın altında 2'li satır). Davet ayrıca Sıralama ekranında ve Ayarlar'da. | 30.11 |
| 6 | **Rahat modda puanın yarısı** (jetonla aynı kural, aşağı yuvarlanır). | 30.11 |
| 7 | **Günlük bulmaca sıralamaya puan vermez** (seri ve kupalar ayrı). | 30.11 |
| 8 | **Tekrar oynamada yalnızca fark:** seviye daha çok yıldızla yeniden bitirilirse `puan(yeni) − puan(eski)` eklenir; aynı yıldızla tekrar 0. | 30.11 |
| 9 | Davet mesajında oyuncunun seviyesi yazar ("…şu an Seviye {n}'deyim…"); hiç seviye bitirmemişse genel mesaj. | 30.11 |

## 2. Play Console'da açılacak tablolar (sahip yapar, Code adımları verir)

Play Games tablosu her oyuncunun gönderdiği **en yüksek tek değeri** tutar, toplamaz. Bu yüzden 3 tablo:

| Tablo | Gönderilen değer | Uygulamada gösterilen |
|---|---|---|
| Haftalık puan | Bu haftanın toplam puanı (yerelde biriktirilir, hafta başında sıfırlanır) | "Bu hafta" = tablonun **haftalık** zaman aralığı |
| Toplam puan | Tüm zamanların toplam puanı (yerelde biriktirilir) | "Tüm zamanlar" |
| En yüksek seviye | Bitirilen en yüksek seviye no | "En yüksek seviye" |

- Sıralama düzeni: büyük değer üstte. Hile koruması: Play'in "aralık dışı skorları gizle" ayarı açık (makul üst sınırlar Code önersin).
- Haftanın sınırı Play Games'in haftalık sıfırlamasıyla eşlenmeli (yerel saat değil); Code doğrulasın.
- İnternet yokken puanlar yerelde kuyrukta bekler, bağlantı gelince gönderilir (kayıt biçimi değişirse geçiş kodu + test — CLAUDE.md "Kullanıcı verisi").
- Mevcut oyuncuların geçmiş ilerlemesi: Toplam puan ve En yüksek seviye ilk girişte mevcut yıldızlardan hesaplanıp gönderilir (rahat mod yarılaması geçmişe uygulanamaz — kayıt rahat mod bilgisini tutmuyorsa tam puan sayılır; Code kaydı kontrol edip raporlasın).

## 3. Ekranlar (önizlemedeki gibi)

- **Ana menü:** Harita | Mağaza satırının altında Sıralama | Davet et.
- **Sıralama:** sekmeler Puan / En yüksek seviye; Puan'da Bu hafta / Tüm zamanlar; açıklama satırı; "Senin sıran" kartı (#sıra + değer, sıralamada değilse "İlk seviyeni bitir…"); ilk 20 liste (ilk 3 madalyalı; senin satırın vurgulu, 20 dışındaysa "⋯" ile sona); altta "Arkadaşını davet et" + "Puan nasıl hesaplanır?".
  - Liste verisi Play Games'ten (herkese açık görünüm). Önizlemedeki adlar örnek veridir.
- **Giriş yok:** "Sıralamaya katıl" kartı, "Google Play Games ile giriş yap" + "Şimdi değil", "Giriş isteğe bağlıdır…" notu. Oyun açılışında otomatik giriş dayatılmaz.
- **İnternet yok:** kart + yerel haftalık/toplam puan + "Yeniden dene".
- **Puan nasıl hesaplanır?** penceresi: 4 kademe tablosu + kural 6–8 maddeleri.
- **Seviye sonu:** jetonun yanında "+{n} puan" (yalnızca puan > 0 ise).
- **Ayarlar:** "Sıralama ve davet" bölümü: Play Games durumu + Giriş/Çıkış, "Arkadaşını davet et".
- **Davet penceresi:** mesaj önizlemesi + "WhatsApp ile gönder" (paket `com.whatsapp`, yoksa genel paylaşım) + "Başka uygulamayla paylaş" + "Kapat". Bağlantı: `https://play.google.com/store/apps/details?id=com.arrowtile.puzzle`.
- Metin anahtarları: `game/js/i18n.js` içindeki `lb.*`, `inv.*`, `settings.social` (tr/en/de/ar). `pv.*` yalnızca önizlemeye aittir, Flutter'a taşınmaz. 1.3.0 dilleri (es/pt/id/ru) çevirileri: `docs/31-fazb-ceviriler.json` (45 anahtar; Sohbet, 5 Aralık 2026). "Google Play Games" adı her dilde çevrilmeden kalır; ru'da sayılar "Очки: {n}" kalıbıyla (çoğul eki sorunu yok, oyundaki "Монеты: {n}" gibi).

## 4. Aynı sürümde zorunlu olanlar

- Uyumluluk + güvenlik denetimi (CLAUDE.md kural 19; yeni SDK: Play Games Services). Önce yalnızca rapor.
- Gizlilik politikası 3.6 (liderlik) ve 3.7 (davet) bölümleri gerçek davranışa göre (Sohbet, 4 dil) + Play veri güvenliği formu: "Kişisel bilgiler: Ad / Kullanıcı kimlikleri" (Play Games oyuncu adı/kimliği) — sahip.
- Yeni Android izni beklenmiyor (Play Games ve paylaşım ek izin istemez); çıkarsa önceden bildirilir.
- Reklam kuralları değişmez; Sıralama ekranına banner konmaz (yalnızca menü/harita).
