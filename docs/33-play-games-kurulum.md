# Arrowtile — Google Play Games kurulum rehberi (Faz B / 1.4.0)

## Kurulum sonucu (7 Aralık 2026, sahip + Sohbet birlikte yaptı) — A–F TAMAM, G bekliyor

Gizli değildir; Code bu değerleri kullanır.

| Ne | Değer |
|---|---|
| Play Games proje kimliği (= uygulama kimliği, manifest `com.google.android.gms.games.APP_ID`) | `54757944475` |
| Bağlı Google Cloud projesi | `arrowtile-239be` (Arrowtile'ın Firebase projesi; seçim listesinde "yeni proje" yoktu, ortak `demir-games-play` bilinçli olarak seçilmedi) |
| Tablo: **Haftalık puan** (liste sırası 1, sınır 1–5.000.000) | `CgkIm9nP_ssBEAIQAw` |
| Tablo: **Toplam puan** (liste sırası 2, sınır 1–200.000.000) | `CgkIm9nP_ssBEAIQBA` |
| Tablo: **En yüksek seviye** (liste sırası 3, sınır 1–999.999) | `CgkIm9nP_ssBEAIQBQ` |

- Üç tabloda: Sayı, ondalık 0, "Önce en büyük", hileli skor koruması açık, simge yok (taslak).
- OAuth onay ekranı: **Üretimde**, Harici; kapsamlar `games`, `games_lite`, `drive.appdata` (üçü hassas olmayan). Logo yok.
- Android kimlik bilgileri (üçü taslak; Play'deki adları "Arrowtile: Ok Bulmacası"):
  1. Şu anki uygulama imzalama anahtarı (SHA-1 51:AD…4E:E8) — korsanlık koruması açık, yeni yüklemeler için asıl kimlik.
  2. Önceki uygulama imzalama anahtarı (SHA-1 6B:64…48:E7; anahtar Kasım 2026'da yükseltilmiş, eski Android sürümleri bu imzayla alabilir) — korsanlık koruması açık.
  3. Yükleme anahtarı (SHA-1 2C:A3…16:10) — korsanlık koruması kapalı (CI deneme paketleri için).
- Özellikler: görünen ad + kısa açıklama 8 dilde, simge `store/play-icon-512.png`, özellik grafiği `store/feature-graphic-tr.png`, kategori Bulmaca; Kaydedilmiş oyunlar KAPALI (yayından sonra kapatılamaz), Recall depolama kapalı.
- Test: test kullanıcısı: sahibin test hesabı, sahibin Android telefonunda (e-posta adresi depoda tutulmaz); sürüm kanalları `internal` + `alpha` eklendi.
- Not (Play Paneli sohbetine): aynı Cloud projesinde Play Paneli'nin `play-paneli-youtube` ve `play-paneli-adsense` web OAuth istemcileri duruyor; ileride ayrı projeye taşınması değerlendirilmeli. Bu kurulumda dokunulmadı.
- Tablo adları 8 dilde girildi (7 Aralık 01:12). Kalan: 3 tablo simgesi (Sohbet, isteğe bağlı) ve 1.4.0 günü G bölümü.

---

Hazırlayan: Sohbet (Genel Müdür), 6 Aralık 2026. Uygulayan: **Tuncay**, kendi Play Console ve Google Cloud hesabından (CLAUDE.md kural 17).
Kaynak: Google'ın resmi belgeleri (developer.android.com/games/pgs/console/setup, …/publish, …/leaderboards; support.google.com/cloud "Manage App Audience"), 6 Aralık 2026'da okundu.
Kararlar: docs/31 (özellikle 10–14).

> Menü adları İngilizce arayüze göre yazıldı; Türkçe Play Console'da adlar biraz farklı olabilir (ör. "Grow users" = "Kullanıcı sayısını artırın"). Bulamadığın adımda ekran görüntüsü at.

## Ne zaman ne yapılır?

| Bölüm | Ne zaman | Oyuncu görür mü? |
|---|---|---|
| A–F (proje, onay ekranı, kimlik bilgisi, test kullanıcısı, 3 tablo) | **Şimdi** (Code kodu yazarken kimliklere ihtiyacı var) | Hayır — taslak olarak durur |
| G (Play Games ayarlarını yayınla) | **1.4.0 günü**, üretime çıkarmadan **en az 2 saat önce** | Mağazada bir şey değişmez; oyuncular ancak 1.4.0 gelince görür |

Gizli bilgi yok: Proje kimliği ve tablo kimlikleri gizli değildir, Code'a ve sohbete yazılabilir. SHA-1 parmak izi de gizli değildir ama **depoya/sohbete yazmana gerek yok**; yalnızca Google Cloud'daki kutuya yapıştırırsın.

---

## A. Google Play Games projesini aç

1. https://play.google.com/console → **Arrowtile: Ok Bulmacası**.
2. Sol menü: **Grow users → Play Games Services → Setup and management → Configuration**.
3. "Oyununuz Google API'leri kullanıyor mu?" sorusunda: **"No, my game doesn't use Google APIs"** → oyun adı "Arrowtile" → **Create**.
   - Neden: Firebase ve Play yükleme hesabımız başka Cloud projelerinde; Play Games için ayrı, temiz bir proje açılır (güvenlik denetimindeki "hesapları ayrıştır" ilkesiyle uyumlu).
4. Sayfanın üstünde **Project ID** (yalnız rakamlar) görünür. **Bunu bana yaz** → Code'a gidecek.

## B. Özellikler (Properties)

1. Aynı sayfada **Properties → Edit Properties**.
2. **Display name:** `Arrowtile: Ok Bulmacası` (mağaza adıyla aynı).
3. **Description:** mağazadaki kısa açıklamayı yapıştır (docs/07, Türkçe kısa metin).
4. Kaydet. Görsel alanları varsa şimdi doldur (yayın günü Publishing ekranı bunları zorunlu isteyebilir): simge = `store/play-icon-512.png`, öne çıkan görsel = `store/feature-graphic-tr.png`.
5. **Game details** sekmesinde diller eklenebiliyorsa 8 dili ekle (tr, en, de, ar, es, pt, ru, id) — tablo adı çevirileri buna bağlı.

## C. OAuth onay ekranı (EN ÖNEMLİ ADIM)

Bu yapılmazsa canlıda yalnız test hesapları giriş yapabilir.

1. **Credentials** bölümünde **Configure** çıkarsa tıkla → Google Cloud'a götürür (Google Auth Platform / OAuth consent screen).
2. **Branding:** Uygulama adı `Arrowtile`, destek e-postası **destek@demirgamesstudio.com** (listede yoksa Google hesabının e-postası), geliştirici iletişim e-postası aynı. Uygulama ana sayfası `https://ttuncaydemirr-beep.github.io/`, gizlilik politikası `https://ttuncaydemirr-beep.github.io/privacy/arrowtile/`.
   - **Logo YÜKLEME.** Logo eklemek Google'ın marka doğrulamasını başlatır ve uzun sürebilir; logo zorunlu değil.
   - Ana sayfa / gizlilik adresi alanında Google alan adı hatası verirse (github.io kabul edilmeyebilir) bu iki alanı **boş bırak** (zorunlu değiller) ve bana yaz.
   - Herhangi bir adımda **"doğrulama" (verification) istenirse dur**, ekran görüntüsü at.
3. **Audience:** Kullanıcı türü **External**.
4. **Data access / Scopes:** listede `games`, `games_lite`, `drive.appdata` üçünün de olduğunu **kontrol et**; eksik olanı ekle. Bu üçü doğrulama gerektirmez.
5. **Audience → Publish app → Confirm.** Durum **"In production"** olmalı. (Test durumunda kalırsa en fazla 100 test kullanıcısı girebilir ve girişleri 7 günde düşer.)
6. Play Console'a dön → **Done**.

## D. Android kimlik bilgisi (iki tane)

Arrowtile "Play uygulama imzalama" kullanıyor; telefonlardaki uygulama Google'ın anahtarıyla imzalı. Bu yüzden asıl SHA-1 Play Console'dan alınır.

**SHA-1 nereden:** Play Console → **Test and release → Setup → App signing** (Uygulama imzalama). Sayfada iki sertifika var:
- **App signing key certificate** (Uygulama imzalama anahtarı) → SHA-1 = **1. kimlik bilgisi**
- **Upload key certificate** (Yükleme anahtarı, 2 Aralık'ta yenilenen "Demir Games Studio") → SHA-1 = **2. kimlik bilgisi** (Code'un CI'da ürettiği deneme paketleri için)

> Bu sayfada yalnız SHA-1 satırını kopyala. **"Sıfırlama talep edin" / anahtar değiştirme düğmelerine dokunma.**

Her biri için:
1. Play Console **Credentials → Add credential → Android**.
2. **Name:** 1. için `Arrowtile`, 2. için `Arrowtile (yükleme anahtarı)`.
3. **Anti-piracy:** 1.'de **açık**, 2.'de **kapalı** (açık olursa CI deneme paketiyle giriş çalışmaz). Play'den (iç/kapalı test veya mağaza) kurulan her sürüm 1. kimlik bilgisiyle çalışır.
4. **Create OAuth client** → Google Cloud açılır: tür **Android**, ad aynı, **Package name** `com.arrowtile.puzzle`, **SHA-1** kutusuna ilgili parmak izini yapıştır → **Create**.
5. Play Console'a dön → **Done** → açılır listeden yeni istemciyi seç → **Save changes** (taslak olarak kaydolur).

## E. Test kullanıcıları

1. **Setup and management → Testers → Add testers** → kendi Google hesabını (Android telefondaki) ekle → **Add**. Birkaç saat içinde çalışır.
2. **Release tracks** sekmesi → **Add tracks** → **Internal testing** ve **Closed testing (Alpha)** → böylece mevcut test kullanıcılarımız da 1.4.0'ı denerken giriş yapabilir.

## F. Üç lider tablosu

**Setup and management → Leaderboards → Create leaderboard**, her tablo için:

| Alan | Haftalık puan | Toplam puan | En yüksek seviye |
|---|---|---|---|
| Name (tr) | Haftalık puan | Toplam puan | En yüksek seviye |
| Score format | Numeric, ondalık yok | Numeric, ondalık yok | Numeric, ondalık yok |
| Ordering | **Larger is better** | **Larger is better** | **Larger is better** |
| Limits (alt – üst) — **yayından sonra değiştirilemez** | 1 – 5.000.000 | 1 – 200.000.000 | 1 – 999.999 |
| Tamper protection | **Açık** | **Açık** | **Açık** |
| List order | 1 | 2 | 3 |
| Icon | 512×512, yazısız (aşağıda) | | |

- **Sıralama düzeni (Larger is better) yayından sonra değiştirilemez** — üçünde de "Larger is better" olduğundan emin ol.
- **Save as draft.** Her tablonun üstünde Play'in verdiği **Leaderboard ID** çıkar (CgkI… ile başlar). **Üçünü bana yaz** → Code'a gidecek.
- **Simge:** 512×512 PNG, yazısız, koyu gri zeminde okunur olmalı. Yayın günü Publishing ekranı tablo simgelerini zorunlu isteyebilir; şimdiden hazırlamak o günü kısaltır. Sohbet `design/colors.json` renkleriyle 3 simge hazırlar (ayrı iş, onayınla); hazır olana kadar boş bırakıp taslak kaydedebilirsin.
- **Çeviriler** (her tabloda dil sekmesi; B-5'teki diller ekliyse):

| Dil | Haftalık puan | Toplam puan | En yüksek seviye |
|---|---|---|---|
| en | Weekly points | Total points | Highest level |
| de | Wochenpunkte | Gesamtpunkte | Höchstes Level |
| ar | نقاط الأسبوع | مجموع النقاط | أعلى مستوى |
| es | Puntos semanales | Puntos totales | Nivel más alto |
| pt | Pontos da semana | Pontos totais | Fase mais alta |
| ru | Очки за неделю | Всего очков | Лучший уровень |
| id | Poin mingguan | Total poin | Level tertinggi |

("En yüksek seviye" oyundaki `lb.tab_level` sekmesiyle birebir aynı. "Haftalık/Toplam puan" Play Games'te görünen tablo adlarıdır; oyundaki "Bu hafta / Tüm zamanlar" sekmeleriyle çelişmez.)

**A–F bitince bana yaz:** Project ID + 3 Leaderboard ID + "onay ekranı In production" + ekran görüntüsü (Credentials bölümünde 2 Android kimlik bilgisi görünsün). Sonra Code'a Faz B görev metnini veririm.

---

## G. Yayın günü (1.4.0) — şimdi YAPMA

0. Önce kontrol: Code'un Faz B kod dalı için **Aşama 2 denetimi** bitti ve birleşik manifestte **yeni izin yok** (docs/32 sonu, kural 19).
1. **Setup and management → Publishing**: eksik bir şey varsa ekran listeler (simge, açıklama vb.) → düzelt → **Publish game**.
2. Bu, mağazada bir şey değiştirmez; değişikliklerin oyunculara ulaşması **2 saate kadar** sürer → 1.4.0'ı üretime en az 2 saat sonra çıkar.
3. Aynı gün: veri güvenliği formu (docs/31 karar 14: Ad + Kullanıcı kimlikleri + Uygulama etkinliği, isteğe bağlı, uygulama işlevselliği, paylaşılıyor) ve stüdyo sitesinde gizlilik 3.6/3.7 (dal `sohbet/arrowtile-gizlilik-faz-b`).
4. 1.4.0 kademeli yayın: ilk aşama **en fazla %20** (kural 15; 1.3.0'daki tek seferlik %100 kararı yalnız o sürüm içindi). **Üretim ekranında yüzdeyi elle %20 yaz — varsayılan %100 gelir** (1.2.4'te bu yüzden atlanmıştı).

## Sık sorunlar

- **Giriş "hata" veriyor (testte):** Hesap Testers listesinde mi? SHA-1 doğru sertifikadan mı (Play'den indirilen paket = App signing; CI deneme paketi = Upload)? Değişiklik sonrası birkaç saat bekle.
- **Canlıda kimse giremiyor:** C-5 (In production) ya da G-1 (Publish game) atlanmış.
- **Tablo oyunda boş:** Herkese açık tablo yalnız etkinliğini paylaşmayı seçen oyuncuları gösterir; ilk günlerde seyrek olması normal.
