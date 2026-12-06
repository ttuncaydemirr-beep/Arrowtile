# Arrowtile — Uyumluluk ve güvenlik denetimi, Aşama 1 (Faz B / 1.4.0 öncesi)

**Tarih:** 6 Aralık 2026 · **Yapan:** Claude Code (denetim görevi: docs/30, aynen) · **Kapsam ek (sahip):** Google Play Games Services (lider tablosu + giriş), WhatsApp daveti, docs/31 kararları.
**İncelenen kod:** main `d07d776` (yayındaki 1.3.0+18 ile aynı oyun kodu; `v1.3.0` = `f676960`).
**Aşama 1 = yalnız inceleme ve rapor.** Hiçbir kod değiştirilmedi. Düzeltmeler sahip onayından sonra ayrı dallarda yapılır (CLAUDE.md kural 20).

**Nasıl yapıldı:** Dört bağımsız inceleme (Android/Play yapılandırması, güvenlik ve veri, performans, Faz B SDK'ları) + Code'un kendi test çalıştırmaları. Bu ortamda Android SDK ve emülatör yok; derleme, Lint ve emülatör sonuçları GitHub Actions günlüklerinden okundu. Play Console'a erişim yok. Bazı dış sayfalara (support.google.com, maven.google.com, api.osv.dev, gizlilik sitesi) ağ engeli nedeniyle ulaşılamadı; bunlar "doğrulanamadı" diye işaretli.

Etiketler: **test edildi** (bu oturumda çalıştırıldı) · **CI'da geçti** (GitHub Actions günlüğü) · **kod incelemesi** (yalnız okundu) · **telefonda denenmeli** / **doğrulanamadı**.

---

## Kısa sonuç

- 🔴 **Kritik sorun yok.** Yayındaki 1.3.0 Google Play'in bugünkü teknik şartlarını karşılıyor (hedef API 36, AAB, 64-bit, 16 KB sayfa, imza).
- 🟠 **1 yüksek öncelikli sorun (mevcut sürüm):** uygulamanın içinde gösterilen sürüm numarası 1.2.4'te kalmış.
- 🟠 **Faz B için 6 önemli tasarım konusu** (otomatik giriş, "çıkış" düğmesi, haftalık sıfırlama saati, kuyruk, yedekten dönüş, gizlilik/veri formu).
- **Eklenecek paket:** `games_services` **5.3.0** (sabit sürüm). WhatsApp için **yeni paket yok**.
- **Yeni Android izni: GEREKMİYOR.**
- **Veri güvenliği formu ve gizlilik politikası değişmeli** (Play Games oyuncu adı/kimliği ve puanlar).
- **Yeni sürüm göndermeye hazır mı?** 1.3.0 zaten yayında ve uyumlu. 1.4.0 (Faz B) henüz yazılmadı; aşağıdaki 🟠 maddeler ve Play Console kurulumu bitmeden Faz B yayına hazır sayılmaz.

---

## ✅ Başarıyla tamamlanan kontroller

| Kontrol | Sonuç | Kanıt / durum |
|---|---|---|
| Flutter testleri | 705/705 geçti | test edildi (bu oturum) |
| Kod analizi (flutter analyze) | 0 hata, 0 uyarı (77 bilgi notu: eski API kullanımı) | test edildi |
| Çeviri doğrulayıcı (8 dil) | geçti | test edildi |
| Web önizleme uçtan uca testi | 375/375 | test edildi |
| Derleme (debug + yayın APK, AAB) | başarılı | CI'da geçti (main run 47571323747, 15/15; yayın derlemesi 47545499080) |
| Android Lint | hata yok; 1 uyarı (Gradle 9.9.3 çıkmış) | CI'da geçti |
| Emülatör testleri: açılış, arka plana alma ve geri dönüş, reklam donma, onay formu, Firebase | geçti | CI'da geçti |
| Oyun kayıt sistemi | kayıt testleri geçti; çıkışta kayıt diske yazılıp sonra kapanıyor | test edildi + kod incelemesi |
| Reklam kuralları (seviye ortasında yok, 1–12 reklamsız, en erken 3 seviyede bir, en az 3 dk) | kodda korunuyor, 97 ilgili test geçti | test edildi (mantık); gerçek reklam telefonda denenmeli |
| Satın alma (onay, bekleyen, iptal, iade) | doğru işleniyor | kod incelemesi + test |
| Depoda gizli bilgi | yok (anahtar, şifre, keystore, servis hesabı, google-services.json yok; git geçmişinde de yok) | kod incelemesi |
| GitHub Actions | en az yetki, eylemler SHA ile sabit, gizli bilgiler yalnız onaylı production işlerinde, günlükte maskeli | kod incelemesi |
| Dependabot | açık PR yok; önerilen güncellemeler elle uygulanmış, derleme sağlam | kod incelemesi |

**Yapılamayan testler (görevdeki liste):** internet kesilmesi, düşük bellek, ekran geçişlerinin gerçek cihazda akıcılığı → **telefonda denenmeli**. Bağımlılık güvenlik açığı taraması (OSV) → **doğrulanamadı** (ağ engeli).

---

## 🔴 Kritik sorunlar

Yok.

---

## 🟠 Yüksek öncelikli sorunlar

**Mevcut sürüm (1.3.0):**
1. **Uygulama içi sürüm numarası yanlış.** `lib/config/ads_config.dart:73` → `AppInfo.version = '1.2.4'`. Yayındaki 1.3.0'da (ve 1.2.5'te) Ayarlar'daki sürüm yazısı, destek e-postasının konusu ve tanılama ekranı "1.2.4" gösteriyor. Destek isteklerinde hangi sürümün kullanıldığı yanlış görünür. Düzeltme küçük: sürümü pubspec'ten otomatik almak + bir test. (kod incelemesi; Code doğruladı)

**Faz B tasarımı (kod yazılmadan önce kararlaştırılmalı):**
2. **Play Games otomatik girişi docs/31 ile çelişiyor.** Play Games v2 uygulama açılırken kendiliğinden giriş dener; docs/31 "açılışta giriş dayatılmaz" diyor. Çözüm: manifestten otomatik başlatıcıyı (`PlayGamesInitProvider`) kaldırmak, SDK'yı yalnız oyuncu "Giriş yap"a bastığında başlatmak, profil oluşturma ekranını kapatmak (`SUPPRESS_GAME_PROFILE_CREATION`). **Telefonda denenmeli.**
3. **"Çıkış" düğmesi Play Games v2'de yok.** Google, çıkışı sistem ayarlarına taşıdı. Ayarlar'daki "Giriş/Çıkış" yerine "Sıralamadan ayrıl" (puan göndermeyi durdurur) + Play Games ayarlarına yönlendirme önerilir; metinler buna göre değişir.
4. **Haftalık sıfırlama saati metni yanlış.** Google'ın belgesine göre haftalık tablolar **Cumartesi→Pazar gece yarısı, sabit UTC-7** sıfırlanır = **Pazar 10:00 Türkiye saati**. Önizlemedeki "her pazar gecesi sıfırlanır" metni 8 dilde düzeltilmeli; uygulamanın yerel hafta sayacı da aynı sınıra (Pazar 07:00 UTC) göre hesaplanmalı.
5. **İnternetsiz kuyruktaki eski haftanın puanı yeni haftaya yazılabilir.** Kuyruğa hafta etiketi konmalı; hafta geçtiyse haftalık puan gönderilmemeli (toplam puan ve en yüksek seviye gönderilir).
6. **Yedekten dönüş / başka hesap.** Kayıt dosyası telefon yedeğine giriyor; yeni cihazda kuyruk ve "katıldı" bayrağı başka bir Google hesabına puan gönderebilir. Davranış tasarlanıp test edilmeli. Oyuncu kimliği yerelde saklanmamalı.
7. **Gizlilik politikası ve veri güvenliği formu aynı sürümde güncellenmeli** (kural 13) — ayrıntı aşağıda.

---

## 🟡 İyileştirme önerileri

- **Performans (hepsi kod incelemesi, ölçülmedi; oyun deneyimi değişmez):**
  - Tahta çizimi animasyon sırasında her karede tamamen yeniden yapılıyor (`board_painter.dart:586 shouldRepaint → true`) ve hiç `RepaintBoundary` yok. Büyük tahtada (28x45) düşük donanımlı telefonlarda kare düşebilir. Önce telefonda ölçülmeli.
  - İpucu hesabı ana iş parçacığında (`engine.dart:91-107`); büyük tahtada kısa takılma olabilir. Önce ölçülmeli.
  - Açılışta Firebase/Remote Config, kayıt ve seviye verisi sırayla bekleniyor. **Banner deneyi kararı (~8 Aralık) bitene kadar dokunulmamalı** (deneyi etkiler).
- **Kayıt yazımı beklenmiyor** (`save_store.dart`): normal akışta sorun yok (çıkışta bekleniyor); sistem uygulamayı tam o an kapatırsa son değişiklik kaybolabilir. Telefonda denenmeli.
- **Gradle:** 9.9.3 çıkmış; `android.newDsl=false` ve `android.builtInKotlin=false` ayarları kullanımdan kalkıyor. Acil değil, ayrı iş.
- **pubspec sürümleri `^` aralıklı;** gerçek sabitleme `pubspec.lock` + CI `--enforce-lockfile` ile sağlanıyor. İstenirse kesin sürüme çekilebilir.
- **Güncel olmayan paket:** `vibration` 3.2.1 → 3.3.0 (doğrudan); birkaç geçişli paket. Güvenlik açığı doğrulanamadı; Dependabot getiriyor.
- **Crashlytics ve Remote Config onaydan bağımsız çalışıyor.** Gizlilik politikası bunu açıkça yazıyor (tutarlı). AB/İngiltere'de çökme verisine onay şartı koymak bir politika kararı; sahibin bilgisine.
- **`legacy/android-native/`** eski proje depoda duruyor; yayına girmiyor. Silinmesi sahip onayıyla ayrı iş.
- **Yayın derlemesinde Lint kapalı** (bir kütüphanedeki Lint aracı hatası yüzünden); ayrı CI işi Lint'i çalıştırıyor. İzlenmeli.
- **Uygulama boyutu:** AAB 62,8 MB, büyük kısmı Play'e giden hata ayıklama sembolleri (kullanıcıya inmez). Gerçek indirme boyutu Play Console'dan bakılmalı. Varlıklar toplam 1,1 MB; kayda değer kazanç yok.

---

## 🔧 Yapılan kod düzeltmeleri

Yok (Aşama 1: yalnız inceleme). Önerilen düzeltme işleri sahip onayına sunulur (aşağıda "Önerilen sıradaki işler").

---

## 📱 Android uyumluluk durumu

- compileSdk **36**, targetSdk **36**, minSdk **24** (`android/app/build.gradle.kts:39,57,58`). Google: 31 Ağustos 2026'dan itibaren güncellemeler API 36 hedeflemeli → **karşılanıyor** (developer.android.com'dan doğrulandı; support.google.com sayfası doğrulanamadı). 2027 için API 37 şartı henüz açıklanmadı/doğrulanamadı; Mayıs 2027 hazırlığı DURUM'da planlı.
- Flutter 3.50.1, AGP 9.5.3, Gradle 9.9.2, Kotlin 2.4.21, Java 17 — uyumlu, yayın derlemesi bunlarla başarılı.
- Edge-to-edge (API 35/36 şartı) açık; geri hareketi (predictive back) destekli.
- Ekran yönü: telefonda dikey, tablet/katlanabilirde serbest. Döndürmede ekran yeniden kurulmuyor.
- İzinler: INTERNET, ACCESS_NETWORK_STATE, AD_ID, VIBRATE (+ reklam, Billing, WorkManager kütüphanelerinden gelenler). **Gereksiz izin yok.** Konum, kamera, mikrofon, rehber, bildirim izni yok.
- Dışa açık bileşen yalnız ana ekran (gerekli). Kütüphanelerin eklediği bileşenler birleşik manifestte ayrıca görülmedi → **doğrulanamadı** (öneri: CI'da birleşik manifesti raporlayan bir adım).
- Yedekleme yalnız oyun kaydı dosyasını kapsıyor; reklam/Firebase dosyaları yedeğe girmiyor.

## 🎮 Oyun performansı

Kod incelemesine göre iyi durumda: oyun döngüsü yalnız animasyon varken çalışıyor, ekran dışı oklar çizilmiyor, tüm zamanlayıcı ve animasyonlar kapatılıyor, sonsuz seviyeler bellekte en çok 6 tane, seviye üretimi arka plan iş parçacığında (CI ölçümü: en zor 28x45 için ortalama ~11 ms, masaüstü işlemcide). Arka plana alınınca ses ve reklam yenileme duruyor. **Gerçek telefonda kare hızı, bellek, pil ve açılış süresi ölçülmedi** → telefonda denenmeli ve Play Console > Android Vitals'tan izlenmeli.

## 🛡️ Güvenlik değerlendirmesi

- Gizli bilgi depoda yok; imza ve reklam/Firebase kimlikleri yalnız GitHub Secrets'tan, onaylı derlemede yazılıyor; test reklam kimliği yayına girerse derleme duruyor.
- Ağ yalnız HTTPS (`usesCleartextTraffic=false`); uygulama kodunda WebView yok (reklam SDK'sı dolaylı getiriyor, kullanılmıyor).
- Kayıtta kişisel veri yok (seviye, yıldız, jeton, ayarlar); şifreleme gerekmiyor.
- Analitik olaylarında serbest metin, kullanıcı kimliği, e-posta yok; `setUserId` ve Crashlytics günlük yazımı yok.
- Onay (UMP) akışı doğru sırada; kişiselleştirilmiş reklam yalnız onayla; içerik derecesi PG.
- Bağımlılık açık taraması: **doğrulanamadı** (OSV'ye erişilemedi). Gradle bağımlılıkları için CI'da ayrı tarama önerilir.

## 🏪 Google Play Store uyumluluk durumu

| Şart | Durum |
|---|---|
| Hedef API 36 | ✅ |
| AAB | ✅ |
| 64-bit (arm64-v8a) | ✅ |
| 16 KB bellek sayfası | ✅ (CI kontrolü; gerçek 16 KB cihazda denenmedi) |
| Uygulama imzalama | ✅ Play App Signing + yeni yükleme anahtarı (2 Aralık doğrulandı) |
| Veri güvenliği beyanı | Kodla tutarlı görünüyor (1 Aralık kaydına göre); Play Console'da doğrulanamadı. **Faz B ile güncellenmeli.** |
| Gizlilik politikası | Uygulama içi metin kodla tutarlı; yayındaki sayfa bu ortamdan okunamadı. **Faz B ile güncellenmeli.** |
| Reklam ve reklam kimliği | ✅ kod tarafı; beyan Play Console'da elle bakılmalı |
| Çocuk politikası | Hedef kitle 13+ (Aileler dışı); kod bununla tutarlı |
| Üçüncü taraf SDK'lar | AdMob, UMP, Firebase (Analytics, Crashlytics, Remote Config), Play Billing — formla tutarlı. Faz B: + Play Games |

---

## Faz B (1.4.0) — sahibin istediği ayrı bölümler

### Eklenecek paketler

| Paket | Sürüm | Neden | Eriştiği veri / izin |
|---|---|---|---|
| `games_services` (Flutter) | **5.3.0 (sabit)** | Play Games girişi + lider tablosu (puan gönder, ilk 20, oyuncunun sırası, haftalık/tüm zamanlar). Doğrulanmış yayımlayıcı, MIT lisansı, aktif bakım, pub puanı 160/160. İçinde Google'ın `play-services-games-v2` 21.0.0 sürümü var. | Play Games oyuncu adı, oyuncu kimliği, puanlar (profil resmi kapatılabilir). **Yeni izin yok.** |
| (beraber gelen) | `games_services_platform_interface`, `play-services-games-v2:21.0.0`, `gson` | Paketin bağımlılıkları | aynı |
| WhatsApp daveti | **yeni paket yok** | Uygulamada zaten bir paylaşım kanalı var (`MainActivity.kt`). WhatsApp'a doğrudan gönderilir, WhatsApp yoksa genel paylaşım penceresi açılır. | Kişi listesine erişim yok, izin yok |

- **Neden 5.4.x değil:** 5.4.0–5.4.2 sürümleri 5–6 Aralık'ta çıktı (1–2 günlük); yalnız arkadaş listesi özelliği ekliyor, bize gerekmiyor. 5.3.0 Ağustos'tan beri yayında ve aynı Google SDK'sını kullanıyor. Paket tek kişinin bakımında ve sık sürüm çıkıyor; bu yüzden sürüm sabit tutulmalı, güncellemeler ayrı iş olarak test edilmeli.
- Paket internet yokken puanları kendisi biriktirmiyor; docs/31'deki yerel kuyruk bizim kodumuzda olacak.
- Kod/taşma testlerinde oyuncu adları (Arapça, Çince, emoji) için yazı tipi ve taşma kontrolü gerekir.

### Yeni Android izni gerekiyor mu?

**Hayır.** Play Games ve WhatsApp paylaşımı yeni izin istemez. Manifeste yalnız izin olmayan şu satırlar eklenir: Play Games proje kimliği (`APP_ID`, gizli değil), profil oluşturma ekranını kapatma ayarı, otomatik başlatıcıyı kaldırma satırı. WhatsApp'ı önceden "kurulu mu" diye sorgulamazsak yeni bir `<queries>` girdisi de gerekmez (manifestte zaten olan `<queries>` bloğu değişmez; önerilen yol). Derlemeden sonra birleşik manifest karşılaştırılıp yeni izin gelmediği doğrulanmalı; gelirse önceden bildirilir.

### Veri güvenliği formuna etkisi (sahip, Play Console)

Mevcut beyana **eklenecekler** (temkinli yol; Google'ın Play Games için ayrı veri güvenliği belgesi bulunamadı, kesin kategori Sohbet'in Play Console kontrolünde netleşmeli):
- **Kişisel bilgiler → Ad** (Play Games oyuncu adı) ve **Kullanıcı kimlikleri** (oyuncu kimliği): toplanıyor, **isteğe bağlı** (yalnız giriş yapan oyuncu), amaç **uygulama işlevselliği**.
- **Uygulama etkinliği** (lider tablosu puanları): toplanıyor, isteğe bağlı, uygulama işlevselliği.
- **Paylaşım:** ad ve puan, oyuncunun Play Games görünürlük ayarına göre diğer oyunculara Google üzerinden görünür. Eksik beyan fazla beyandan risklidir; temkinli yol "paylaşılıyor" işaretlemektir. Karar sahip + Sohbet.
- Davet için **ek veri yok**, form değişmez.

### Gizlilik politikasına etkisi (Sohbet, stüdyo sitesi + uygulama içi metin, 8 dil)

- **3.6 Liderlik:** isteğe bağlı Play Games girişi; oyuncu adı, kimliği ve puanların Google Play Games'e gittiği (Google'ın politikası geçerli); adın/puanın görünürlük ayarına göre başkalarına görünebildiği; oyunun girişsiz ve internetsiz oynanmaya devam ettiği; Arrowtile'ın bu bilgileri kendi sunucusunda tutmadığı; silmenin Google hesabı/Play Games ayarlarından yapıldığı.
- **3.7 Davet:** oyuncunun kendi başlattığı paylaşım; mesajda yalnız seviye numarası + mağaza bağlantısı; kişi listesine erişilmediği; ödül olmadığı.
- Üçüncü taraf hizmetler listesine **Google Play Games Services** eklenmeli; tarih güncellenmeli; uygulama içi gizlilik metni (`privacyUpdated`, ARB'ler, taşma testi) siteyle aynı tarih ve içerikte olmalı.

### docs/31 kararlarının değerlendirmesi

- Kararlar teknik olarak uygulanabilir. Düzeltilmesi gerekenler: otomatik giriş (🟠2), "Çıkış" (🟠3), "pazar gecesi" metni (🟠4), kuyruk (🟠5), yedek (🟠6).
- **Geçmiş puan:** kayıt rahat modu seviye başına tutmuyor (yalnız genel ayar). docs/31'deki "bilinmiyorsa tam puan" kuralı uygulanır. Eski kayıtları dönüştürmek gerekmiyor (yeni alanlar eksikse varsayılan alınır); ama eski kaydın yeni sürümde bozulmadan açıldığını gösteren test ve tek seferlik "geçmiş puan hesaplandı" bayrağı şart. Yıldızlar ve açılmış seviyeler hiçbir koşulda sıfırlanmaz.
- **Hile koruması önerilen sınırlar** (Play Console, her tabloda "kurcalama koruması" açık): Toplam puan 1 – 60.000.000; Haftalık puan 1 – 1.500.000; En yüksek seviye 1 – 99.999. Sıralama düzeni "büyük olan üstte" yayından sonra değiştirilemez.
- Herkese açık tablo yalnız etkinliğini paylaşmayı seçen oyuncuları gösterir; liste seyrek olabilir → boş durum metni gerekir. Google Play hizmetleri olmayan cihazlarda giriş başarısız olur → sakin bir mesaj gerekir.

---

## 📋 Manuel yapılması gereken kontroller (Play Console / Google Cloud — sahip, Sohbet rehberliğinde)

**Şimdi (1.3.0):**
1. Android Vitals: çökme, ANR, yavaş açılış (kural 16); Crashlytics ve yorumlar.
2. Uygulama paketi gezgini: 1.3.0 (18) için hedef API, 64-bit, 16 KB uyarısı yok mu; gerçek indirme boyutu.
3. Pre-launch raporu (cihaz testleri).
4. Veri güvenliği formu, reklam kimliği beyanı, hedef kitle (13+), içerik derecelendirmesi: güncel mi.
5. AdMob: `app-ads.txt` yayında mı (depoda yalnız örnek var; doğrulanamadı).

**Faz B için (kod yazılmadan önce/paralel):**
6. Play Games Services projesi kurulumu; **proje kimliğini** Code'a verin (gizli değil).
7. Google Cloud'da OAuth onay ekranı (kapsamlar: games, games_lite, drive.appdata) ve **yayınlanması** — yayınlanmazsa canlıda yalnız test hesapları giriş yapabilir.
8. Android kimlik bilgisi: paket adı + **uygulama imzalama anahtarının SHA-1'i** (Play Console > Uygulama imzalama sayfasından; değeri depoya/rapora yazılmaz).
9. Üç tablo: Haftalık puan, Toplam puan, En yüksek seviye — "büyük olan üstte", tamsayı, yukarıdaki sınırlar, kurcalama koruması açık, 8 dilde ad. Tablo kimliklerini Code'a verin.
10. Test hesapları/test kanalı ekleme; tabloları ve projeyi uygulamayla aynı gün **yayınlama**.
11. Veri güvenliği formu ve gizlilik politikası güncellemesi (yukarıda).

---

## Yeni sürüme hazır mı?

- **1.3.0:** yayında; teknik ve politika açısından engel yok. Tek düzeltme önerisi sürüm yazısı (🟠1); bir sonraki sürümde düzeltilebilir.
- **1.4.0 (Faz B):** henüz yazılmadı. Göndermeden önce: 🟠2–7 çözülmüş, Play Console kurulumu (6–10) tamamlanmış, veri güvenliği formu + gizlilik politikası güncellenmiş, birleşik manifest yeni izin olmadığını doğrulamış ve telefonda giriş, puan gönderme, internetsiz kuyruk, davet denenmiş olmalı. Bunlardan sonra Aşama 2'nin (Faz B kod dalı üzerinde) ikinci denetim turu önerilir.

## Önerilen sıradaki işler (sahip onayına)

1. Küçük düzeltme dalı: `AppInfo.version` pubspec'ten okunsun + test (🟠1).
2. Faz B kod işine bu rapordaki kararlarla başlamak (paket `games_services` 5.3.0; otomatik giriş kapalı; "Sıralamadan ayrıl"; hafta sınırı Pazar 07:00 UTC; kuyruğa hafta etiketi; yedek davranışı).
3. Sohbet: `lb.week_note` metninin 8 dilde düzeltilmesi; gizlilik 3.6/3.7 son hâli; veri güvenliği formu adımları; Play Games kurulum rehberi.
4. İsteğe bağlı: CI'a birleşik manifest raporu ve Gradle bağımlılık taraması adımı; performans ölçümünden sonra çizim iyileştirmesi.
