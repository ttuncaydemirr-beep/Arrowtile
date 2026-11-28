# Arrowtile — Durum ve devir notu

> **Yeni sohbet için:** Bu dosyayı baştan sona oku, sonra "Sıradaki işler" listesindeki ilk açık maddeden devam et.
> Her büyük adımdan sonra bu dosyayı güncelle (tarih + ne değişti). Son güncelleme: **28 Kasım 2026** (1.2.4 kod tarafı bitti).

## 1. Özet

| | |
|---|---|
| Uygulama | **Arrowtile: Ok Bulmacası** — `com.arrowtile.puzzle` (Flutter; web önizleme `game/`) |
| Geliştirici | **Demir Games Studio** (Play Console kişisel hesap, %15 hizmet ücreti grubu) |
| Üretimdeki sürüm | **1.2.4 (versionCode 16)** — 28 Kasım 2026'da üretime çıktı, kademeli yayın (ilk aşama ≤ %20). Önceki: 1.2.3 (15), 24 Kasım'dan beri %100 |
| Kapalı test (Alpha) | 1.2.3 (15); 35 adres davetli, test programı açık kalıyor (yeni sürümler önce oraya) |
| Dahili test | 1.2.3 |
| Diller | tr, en, de, ar (Arapça RTL). 1.3.0'da es, pt, id, ru eklenecek |
| Gizlilik | https://ttuncaydemirr-beep.github.io/privacy/arrowtile/ (stüdyo sitesi deposu ayrı; tarih 19 Kasım 2026) |
| Destek e-postası | nilkaren.tuncay.demir@gmail.com |
| AdMob | Uygulama **Hazır**, Google Play'e bağlı, app-ads.txt doğrulandı (25 Kasım). 3 reklam birimi (banner, geçiş, ödüllü). EEA onay mesajı yayında (Rıza ver / Rıza verme / Seçenekleri yönet; en, de, tr) |
| İçerik derecelendirmesi | PEGI 3; hedef kitle 13+ |
| Satın alma | `remove_ads` 2,99 USD (Play Billing 9.1.0, `in_app_purchase_android` 0.5.5) |

Sahip yalnızca telefondan çalışıyor (iPhone + bir Android). Tüm konuşma **Türkçe**. Para kazanmak ana hedef.

## 2. Kalıcı kurallar ve kararlar

- **Oyun kuralları:** seviye ortasında reklam yok; geçiş reklamı en erken 3 tamamlanan seviyede bir ve ≥3 dk arayla; **ilk 12 seviye reklamsız**; banner yalnızca **menü ve harita**da (56 dp sabit yuva, butonlarla ≥16 dp boşluk); süre sınırı yok; 3 can; geri alma yok.
- **Banner deneyi (Remote Config):** `banner_menu_enabled`, `banner_map_enabled`, `banner_holdout_pct` (varsayılan 50). Yani oyuncuların **yarısı banner görmüyor**. Karar tarihi **~8 Aralık 2026**: banner grubunda belirgin kayıp yoksa holdout'u 0 yap (herkese banner). Ayrıntı: docs/27. (Firebase konsolunda parametrelerin tanımlanıp tanımlanmadığı doğrulanmadı — yoksa koddaki varsayılanlar geçerli.)
- **E-posta kuralı:** yalnızca ilk yayında e-posta (24 Kasım'da 35 kişiye tek tek gönderildi); sonra **5 güncellemede bir**. Asla toplu/BCC değil, herkese ayrı e-posta.
- **Yorumlar:** yanıtla, kısa/samimi, kullanıcının dilinde, imza "– Demir Games Studio"; puan isteme, ödül vaat etme.
- **Ekip:** ajanlar Sonnet; en fazla 3 Opus. Her işten önce sahibe iş + büyüklük söyle, onay al.
- **Görseller:** varsayılan renk/font yok; renkler yalnızca `design/colors.json`'dan (CI kontrol ediyor).
- **Reklam güvenliği:** sahip/aile/test kullanıcıları reklamlara tıklamaz (uyarıldılar). Sahibin Android telefonu AdMob'da test cihazı olarak kayıtlı.

## 3. Yayın akışı (nasıl yüklenir)

1. Değişiklik bir dalda yapılır → `ci.yml` 13/13 yeşil olmalı (emülatör "resume" testi ara sıra kararsız; tekrar çalıştır).
2. `main`'e fast-forward (ruleset: main silinemez, force-push yok).
3. `release.yml` dispatch, `inputs[track]=internal+alpha` → **`production` ortamı sahibin onayını ister** (GitHub Actions → Review deployments → Approve). İç teste yükler, `tools/play_promote.py` kapalı teste (alpha) yükseltir; Play değişiklikleri **otomatik incelemeye** gönderiyor.
4. Üretime: sahip Play Console'da kapalı testteki sürümü **Sürümü yükselt → Üretim** ile çıkarır (servis hesabının üretim izni **yok**, bilinçli). Güncellemelerde **%20 kademeli yayın**.
5. Mağaza görselleri: `store/` + `play-listing.yml` (`dry_run` önce, sonra gerçek; yine production onayı).
- Gizli anahtarlar GitHub secrets'ta (depo düzeyi). Python bağımlılıkları `tools/requirements-play.txt` (hash'li).

## 4. Hesaplar ve anahtarlar

**Play API servis hesabı anahtarları:** Google Cloud'da tek servis hesabı, birden çok uygulamada kullanılan JSON anahtarları (kullanımda, SİLME). Anahtarların yalnızca GitHub Secrets'ta (`PLAY_SERVICE_ACCOUNT_JSON`) durur; hangi anahtarın hangi uygulamada kullanıldığı (anahtar kimlikleri, proje adları) bu herkese açık depoda tutulmaz — sahipte / Sohbet'in özel notlarında. Bir anahtar birden çok uygulamada ortak (denetim 2026-11 madde 7: 1.3.0 öncesi ayrıştırılacak). Telefondaki JSON anahtar dosyaları 25 Kasım'da silindi.

**Yükleme (upload) anahtarı:** Play'de kayıtlı yükleme sertifikası, GitHub secret'ındaki (`ANDROID_KEYSTORE_BASE64`) keystore ile eşleşiyor; bu keystore'un **yedeği yok**. Sahibin elindeki eski yükleme anahtarı zip'i Play'deki sertifikayla **eşleşmiyor** ve kullanılmıyor (parmak izleri sahipte). → Plan: kontrollü yükleme anahtarı sıfırlama (aşağıda; madde 2 + 7 birlikte).

**GitHub güvenlik ayarları (yapıldı):** `production` ortamı (yalnız main, onaylayıcı sahip, admin bypass kapalı); ruleset "main koruması"; Dependabot alerts + security updates + grouped; private vulnerability reporting; push protection; Pages kapalı.

**Hesap güvenliği:** Google ve GitHub'da 2FA açık. Play Console: geliştirici adı, web sitesi (stüdyo sitesi), **tacir** durumu (6 uygulamada beyan), gizlilik adresi tamam.

## 5. Sıradaki işler (sırayla)

- [ ] **İlk hafta takibi** (24 Kas – 1 Ara): yükleme, çökme/ANR, reklam geliri, yorumlar. Sahip "rapor" der.
- [ ] **1.2.4** (küçük-orta) — Claude Code'da, dal `claude/upbeat-turing-najevq`. **Kod + metinler bitti; sahip onayıyla main'e birleştirildi (28 Kasım 2026, e23c34e, main CI 13/13, Deneme APK güncel).** **Yayın akışı çalıştı (28 Kasım 2026, release #17, sahip onaylı):** versionCode 16 (1.2.4) iç teste yüklendi ve kapalı teste (alpha) yükseltildi, Play otomatik incelemeye gönderdi. Flutter 3.50.1, AAB sembolleri 4 kütüphane × 3 ABI tamam. **28 Kasım 2026: üretime çıktı (kademeli).** Kalan: v1.2.4 etiketi (bekliyor, aşağıda), ilk günler Crashlytics + yorum takibi (kural 16).
  - [x] CI: Flutter **3.50.1**'e sabit (ci + release, `FLUTTER_VERSION`), release'te önbellek kapalı; Dependabot `cooldown` 7 gün.
  - [x] Satın alma: iptalde 90 sn kilit kalktı (eklentinin ürün adı boş `canceled`/`error` öğesi işleniyor); iade: reklamsızlık art arda ≥2 "yok" yanıtı + ilk yanıttan 24 saat sonra kalkar (`ads.refundMiss/refundMissAt`, yalnızca sayaç varken kayda yazılır; 1.2.3 kaydı geçiş testi var). Testler: `billing_cancel_test`, `refund_revoke_test`. **Telefonda denenmeli** (lisans testçisiyle vazgeç / satın al / iade + 24 sa; adımlar Code oturumunda verildi).
  - [x] Yedekleme yalnızca `FlutterSharedPreferences.xml` (eskiden admob/UMP/Firebase dahil 8 dosya). Emülatörde yedek→sil→geri yükle testi CI'da (`.github/scripts/smoke-backup.sh`).
  - [x] Onay cümlesi: Sohbet'in 4 dil metni oyuna kondu (`game/js/i18n.js` `privacy.p_analytics` son kısmı → ARB; sahip talimatıyla Code yaptı). Gizlilik tarihi 2026-11-28 (`privacy.js` UPDATED = `AppInfo.privacyUpdated`). Taşma testi `privacy_layout_test` (de/ar/tr/en, 320x568 ve 360x640, yazı 1.3×). Stüdyo sitesindeki politika güncellemesi Sohbet'te (tarih 2026-11-28 ile aynı olmalı).
  - [x] Native debug sembolleri: AAB'de libflutter/libapp/libdartjni/libdatastore için `.sym` zaten var (Flutter 3.50 kendiliğinden). Ayar değişmedi; CI + release'e denetim eklendi (`tools/check-aab-symbols.py`). Play uyarısının tam metni sahipten bekleniyor; 1.2.4'te uyarı sürerse yeniden bakılacak.
  - [x] Dependabot #4–#8 (setup-java 6.3.0, setup-node 7.1.0, download-artifact 8.0.2, checkout 7.0.1, upload-artifact 7.0.2) uygulandı: SHA'lar etiketlerle doğrulandı, girdiler uyumlu, CI yeşil. `release.yml` bunlarla ilk kez gerçek yayında çalışacak. Sonraki sürüme ertelenen güncelleme yok.
  - [x] Sürüm 1.2.4+16.
  - [x] Sürüm notları (Sohbet metni) `release-notes/*.txt`'de (330–430 karakter).
  - [ ] Web önizleme (`game/js/ads.js`, `tools/test-ads.js` 8b) iade kuralı eşitlemesi → Sohbet (acil değil).
  - Sonra: sahip onayı → main → `release.yml` (internal+alpha) → %20 kademeli üretim → v1.2.4 etiketi (kural 14).
- [ ] **Native debug sembolleri (1.2.5'te düzeltilecek; Code).** Play 16 (1.2.4) için yine "yerel kod içeriyor ve hata ayıklama sembolleri yüklemediniz" dedi. **Bulgu (CI ölçümü, 28 Kasım):** `ndk.debugSymbolLevel` hiçbir yerde ayarlı değil ama AGP/Flutter yine de AAB'ye `BUNDLE-METADATA/com.android.tools.build.debugsymbols/<abi>/*.so.sym` koyuyor: 4 kütüphane × 3 ABI = 12 dosya, hepsi gerçek `.symtab` içeriyor (libflutter 13–17 MB, libapp 7–8 MB). Yani paket doğru; Play sürüm ekranı yalnızca AAB içindeki sembolleri "yüklenmiş" saymıyor. **Düzeltme (dal `claude/upbeat-turing-najevq`, d3d210a, main'e birleştirilmedi):** `release.yml` sembolleri çıkarıp (`tools/check-aab-symbols.py --extract`) yükleme aracının `debugSymbols` girdisiyle Play'e ayrıca yüklüyor (API: deobfuscationfiles, tür nativeCode; r0adkll v1.1.5 destekli). Gerçek etkisi ancak bir sonraki yayında görülür. Sahip isterse kontrol: Play Console → Uygulama paketi gezgini → 16 → İndirilenler'de "Yerel hata ayıklama sembolleri" durumu.
- [x] **`v1.2.4` etiketi atıldı** → `68f2895` (Release AAB #17, versionCode 16), `tag.yml` #1, sahip onaylı (28 Kasım 2026).
- [x] **`v1.2.3` etiketi: vazgeçildi; 1.2.3 kaydı `a80b605`** (Release AAB #16, versionCode 15). Sahip kararı (28 Kasım 2026): PAT eklenmiyor. Neden: Actions anahtarı, iş akışı dosyaları main'dekinden farklı eski bir kayda etiket yazamıyor.
- [ ] 1.2.4 bittikten sonra Code: güvenlik denetimi (belgedeki standart görevle). **28 Kasım 2026 kapsam genişletildi (sahip):** aynı denetim Android/Play uyumluluğu + performans + testler görevini de kapsar (sahibin "Android uygulaması ve Google Play uyumluluk denetimi" metni; Sohbet hazır mesajı verdi). Aşama 1 yalnız inceleme/rapor; düzeltmeler onaydan sonra ayrı dalda, 1.2.4 %100 olduktan sonra. Sohbet araştırması: targetSdk 36 zorunlu (31 Ağu 2026) → Arrowtile 36, uyumlu; 16 KB sayfa boyutu zorunluluğu 1 Şubat 2027 → Code doğrulayacak. Belge: "Geliştirme ve Güvenlik Kuralları" https://claude.ai/artifact/R1aCgNoiSAruVZ8dug9CSY ("Güvenlik denetimi" bölümü; önce yalnızca inceleme ve rapor, düzeltmeler onaydan sonra).
- [ ] **Denetim (uyumluluk + güvenlik, 28 Kasım 2026) — Aşama 1 raporu verildi; Aşama 2 sahip onayı:** (Code; ayrı dal; 1.2.4 %100'e çıktıktan sonra; birleştirme ve yayın onayla)
  - Onaylı (küçük, tek dal): **1** 16 KB hizalama ölçümü CI'ya (Play uyumlu dedi; bozulmayı yakalasın) · **3** native semboller Play'e ayrıca yüklensin (`d3d210a` dalda hazır) · **8** Dependabot Gradle'ı da izlesin · **11** CI `flutter` işinin yazma yetkisi yalnız gereken adıma · **12** yayın günlüğü uyarıları (r0adkll `track`→`tracks`, pip notu).
  - Onaylı, sonra (orta, ayrı dal): **4** Android Lint CI'da.
  - Ertelendi: **5** 61 eskiyen API kullanımı (`material.dart`→`material_ui`) — bir sonraki büyük Flutter güncellemesinden önce; 1.3.0 dilleri öncelikli.
  - **2 + 7** (yükleme anahtarı sıfırlama + servis hesabı ayrıştırma): birlikte, 1.3.0'dan önce; zamanı sahip söyleyecek, şimdilik dokunulmaz. **6**: depo GİZLİ YAPILMIYOR (ücretsiz planda gizli depoda production ortamı/onaylayıcı/kural seti çalışmaz); yerine güncel belgelerdeki altyapı ayrıntıları temizlenecek (geçmiş yeniden yazılmaz) + Deneme APK'nın herkese açık olmaması için seçenek (Code, ayrı iş). **Tamam (29 Kasım 2026, 364da03 main'de).** **9, 10**: olduğu gibi. **4** (Lint): onaylı; Code başladı (29 Kasım 2026, dal `claude/upbeat-turing-najevq`; ayrı, derlemeyi durdurmayan CI işi; önce rapor).
  - Kritik bulgu yok; yenilenmesi gereken anahtar yok. Manuel kontrol listesi (veri güvenliği formu, hedef kitle, App bundle explorer) Sohbet/sahipte.
- [ ] **Yükleme anahtarı sıfırlama** (1.2.4 yayınlandıktan sonra): yeni keystore üret → sahibe zip (iki yere yedek) → Play Console "Sıfırlama talep edin" + PEM → GitHub secret'larını güncelle. ~2 gün güncelleme yüklenemez.
- [ ] **Banner deneyi kararı** (~8 Aralık).
- [ ] **1.3.0** (orta, Sonnet; Aralık başı): es/pt/id/ru oyun içi metinler + **Kiril font** (Readex Pro'da Kiril yok) + taşma testleri + bu dillerde mağaza sayfaları/ekran görüntüleri + gizlilik sayfası çevirileri (stüdyo sitesi sohbeti) + AdMob EEA mesajına es/pt. Not: Rusya'da Google reklam/IAP yok; Rusça CIS için.
- [ ] **Simge denemesi** (Play mağaza girişi deneyi, `store/icon-candidates/`), 1.3.0 ile.
- [ ] **Faz B** (Ocak): liderlik tablosu, WhatsApp davet. **Aynı sürümde zorunlu (Sohbet):** stüdyo sitesindeki Arrowtile gizlilik politikasında 3.6 (liderlik) ve 3.7 (davet) bölümlerini "yaklaşan sürüm" ifadesinden çıkarıp gerçek davranışa göre güncelle (4 dil, yeni tarih) + Play veri güvenliği formuna "Kişisel bilgiler: Ad/Kullanıcı kimlikleri" (Play Games oyuncu adı/kimliği) ekle (sahip yapar). 28 Kasım 2026 kontrolü: politika 1.2.4 ile birebir uyumlu.
- [ ] **Hedef API 37 + Android 17 — Mayıs 2027'de hazırlık başlasın** (Sohbet araştırması, 28 Kasım 2026): Play'de hedef API 37 Ağustos 2027'de zorunlu; Android 17 büyük ekranlarda yön kilidini kaldırıyor (bizde telefon dikey kilidi `orientation_policy.dart`, en kısa kenar < 600 dp; tablet/katlanabilirde zaten kilit yok — 1.2.2). Şu an: targetSdk 36 (Code doğruladı).
- [ ] İleride: Play API anahtarlarını tek anahtarda toplama (yükleme anahtarı yenilemesiyle birlikte, sırayla).

## 6. Bilinen notlar

- **Kural 14 (etiket) notu:** etiket yayından hemen sonra `tag.yml` ile atılmalı. Yayın kaydı ile etiketleme anı arasında `.github/workflows/` dosyaları değiştiyse GitHub gönderimi reddeder ("refusing to allow a GitHub App to create or update workflow … without workflows permission"); GITHUB_TOKEN bu yetkiyi alamaz, PAT kullanılmıyor (sahip kararı). `tag.yml` değişecekse önce dalda gösterilir.

- Play Console uyarıları: Flutter motoru/eklentilerden gelen eski edge-to-edge API çağrıları (bizim kodda yok) — kütüphane güncellemeleriyle kalkar.
  28 Kasım 2026 kontrolü (sahibin ekran görüntüsü, 1.2.3): (1) "Uçtan uca ekran tüm kullanıcılara gösterilmeyebilir" — `enableEdgeToEdge()` 1.2.2'den beri MainActivity'de var, iş yok. (2) "Desteği sonlandırılmış API" = `LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES`, kaynak `k1.t` (küçültülmüş androidx.activity sınıfı; `enableEdgeToEdge()` bunu yalnızca Android 9–10'da ayarlar). Bizim kodda yok; bilinen kütüphane uyarısı, iş yok. Sembol uyarısı bu sayfada görünmedi → 1.2.4 yüklenince yeniden bakılacak.
- Harita başlığı tr/ar'da dar ekranda iki satıra bölünüyor (kesilmiyor).
- Güvenlik raporları: ilk denetim (19 Kas) bulguları 1.2.3'te kapandı; ikinci denetim (22 Kas) kalanları yukarıdaki 1.2.4 listesinde. "Secret'ları ortama taşı" ve "servis hesabını yalnız test kanalına sınırla" önerileri bilinçli olarak uygulanmadı (onay kapısı korumayı sağlıyor).
- Sürüm geçmişi ayrıntıları: docs/17 (changelog) ve docs/27–29.

## 7. Değişiklik günlüğü

- **28 Kasım 2026:** Kök dizine `CLAUDE.md` eklendi (sahibin yazdığı Claude çalışma kuralları: her oturumda önce CLAUDE.md ve bu dosya okunur, her iş ayrı dalda yapılır, onaysız ana dala birleştirme yok, raporlarda "test edildi / derlendi, test edilemedi / telefonda denenmeli" işaretleri). Yalnızca belge; oyun kodu değişmedi.
- **28 Kasım 2026:** 1.2.4 işi Claude Code tarafına verildi (sahip kararı). Sohbet tarafı 1.2.4'e dokunmaz.
- **28 Kasım 2026:** `CLAUDE.md`'ye iki ekleme (sahip onaylı): 7. maddeye "yalnızca 00-DURUM.md güncellemeleri onaysız ana dala gidebilir" istisnası; yeni "İş bölümü: Sohbet ve Code" bölümü (Code: kod/derleme/test/sürüm; Sohbet: karar, araştırma, mağaza, gizlilik, web önizleme, Code'u kontrol). Code'un 1.2.4 dalı bunları ana dalı aldığında görür.
- **28 Kasım 2026:** 1.2.4 kod tarafı bitti (Code, dal `claude/upbeat-turing-najevq`, CI 13/13): Flutter 3.50.1 sabit, satın alma iptal/iade düzeltmeleri, yedek yalnızca kayıt dosyası, AAB sembol denetimi, 5 GitHub Actions güncellemesi, sürüm 1.2.4+16. Bekleyen: Sohbet'ten onay cümlesi + sürüm notları, sahip onayıyla birleştirme ve yayın.
- **28 Kasım 2026:** 1.2.4 metinleri (Sohbet) oyuna kondu: onay cümlesi 4 dil + gizlilik tarihi 2026-11-28 + sürüm notları; taşma testi eklendi; CI 13/13. Bekleyen: sahip onayıyla main'e birleştirme ve yayın.
- **28 Kasım 2026:** 1.2.4 sahip onayıyla main'e birleştirildi (ileri sarma, e23c34e); main CI 13/13. Sırada: sahip onayıyla yayın (`release.yml` internal+alpha → %20 üretim) ve v1.2.4 etiketi.
- **28 Kasım 2026:** Stüdyo sitesindeki Arrowtile gizlilik politikası güncellendi (Sohbet, sahip onaylı; site deposu `5892ada`): tarih 28 Kasım 2026, 3.4 bölümünün son cümlesi 1.2.4 onay davranışıyla eşitlendi (Analytics yalnızca onayla; reklamlar form seçiminden sonra; onay yoksa kişiselleştirilmemiş/sınırlı reklam), 4 dil. Oyundaki metinle uyumlu.
- **28 Kasım 2026:** 1.2.4 yayın akışı (release #17) başarılı: iç test + kapalı test (versionCode 16), Play incelemesinde. Üretim sahip tarafından Play Console'dan, %20 kademeli.
- **28 Kasım 2026:** Üretim sürümü oluşturulurken Play, 16 (1.2.4) için yine "yerel kod içeriyor ve hata ayıklama sembolleri yüklemediniz" uyarısı verdi → 1.2.4'teki sembol düzeltmesi AAB'ye yansımamış. Yayını engellemez; Code sonraki sürümde inceleyip düzeltecek. Aynı ekranda desteklenen cihazlarda kayıp yok (artık desteklenmeyen: 0).
- **28 Kasım 2026:** Sembol uyarısı incelendi: AAB'deki 12 .sym dosyası gerçek sembol tablosu içeriyor, Play yine de uyarıyor → 1.2.5'te semboller `debugSymbols` ile ayrıca yüklenecek (dalda hazır). v1.2.3 etiketi oturum izni yüzünden atılamadı (karar sahipte).
- **28 Kasım 2026 (23:18 TSİ):** 1.2.4 (versionCode 16) üretime çıktı, kademeli yayın (sahip Play Console'dan; hedef ilk aşama %20, kural 15). Sırada: Code v1.2.4 + geriye dönük v1.2.3 etiketi; birkaç gün Crashlytics/yorum takibi (kural 16); sorun yoksa %100; ardından yükleme anahtarı sıfırlama ve güvenlik denetimi.
- **28 Kasım 2026:** 1.2.4 (16) üretime çıktı, kademeli yayın. v1.2.4 / v1.2.3 etiketleri atılamadı (Code oturumunun etiket yazma izni yok); kayıtlar doğrulandı, karar sahipte.
- **28 Kasım 2026:** Sohbet kontrolü — Code'un `.github/workflows/tag.yml` (0ef80dd) akışı incelendi: yalnız elle, production onaylı, etiketin üzerine yazmaz/silmez, kayıt main'de ve pubspec sürümü eşleşmeli, yetki yalnız etiket göndermek. İçerik uygun. Not: dosya main'e doğrudan gitti; kural 7'ye göre sahip onayı gerekiyordu (sahibe soruldu). Aynı gün CLAUDE.md'ye "Denetimler" bölümü (18–21) ve docs/30-uyumluluk-denetimi-gorevi.md eklendi (sahip onaylı).
- **28 Kasım 2026:** v1.2.4 etiketi atıldı (tag.yml, 68f2895). v1.2.3 GitHub kısıtı yüzünden Actions'tan atılamadı (eski kayıtta farklı iş akışı dosyaları); sahip Releases'tan atacak. Not: tag.yml main'e sahibin "tag.yml dosyasını ana dala gönder" mesajıyla gitti; bundan sonra iş akışları dahil her dosya önce dalda gösterilip onayla birleştirilir (kural 7).
- **28 Kasım 2026:** Etiketler: v1.2.4 → 68f2895 atıldı (tag.yml #1, sahip onaylı). v1.2.3 → a80b605 (tag.yml #2) tüm denetimlerden geçti ama GitHub reddetti: o kayıttaki iş akışı dosyaları (play-promote.yml) main'dekinden farklı, GITHUB_TOKEN'ın 'workflows' yetkisi yok. Sohbet önerisi: v1.2.3 etiketinden vazgeç, PAT ekleme (karar sahipte; Code'a mesaj verildi). Ders: etiket yayından hemen sonra atılmalı.
- **28 Kasım 2026 (23:59):** Play Console sürüm ekranı: 1.2.4 aşamalı sunum **%100** (178/178 ülke) — kural 15'teki ilk aşama ≤%20 uygulanmamış (üretim ekranında oran varsayılan kaldı). Play oranı geri düşüremez; Sohbet önerisi: durdurma, 2–3 gün Crashlytics/yorum takibi, sorun olursa 'Kullanıma sunumu durdur'. Sonraki yayınlarda üretim ekranında oranı %20 yapmak kontrol listesine alınacak. Aynı ekranda: güncelleme 826 KB, yükleme başarısı değişimi %0,00.
- **29 Kasım 2026:** Play Console paket ayrıntısı (16 / 1.2.4): **Bellek sayfa boyutu: 16 KB'ı destekler** → denetimdeki 16 KB bulgusu Play tarafından doğrulandı (CI ölçümü artık yalnız gerilemeyi önlemek için, düşük öncelik). Aynı ekran: hedef SDK 36, API 24+, arm64-v8a/armeabi-v7a/x86_64, R8 tam mod, 13 izin (denetimde gerekli mi kontrol edilecek). Sahip telefonda satın alma denemelerini yaptı: sorun yok (telefonda denendi).
- **29 Kasım 2026:** Denetim 1. aşama raporu (Code) geldi: 🔴 yok. Sohbet değerlendirmesi ve sahibe önerilen kararlar: (1) 16 KB → Play'de doğrulandı, CI ölçümü küçük işe dahil; (3) sembol düzeltmesi d3d210a, (8) Dependabot Gradle, (11) CI yazma yetkisini daraltma, (12) yayın günlüğü uyarıları → tek dalda onay önerildi; (4) Lint ayrı iş, sonra; (5) material_ui geçişi ertelensin (bir sonraki büyük Flutter güncellemesinden önce); (2) yükleme anahtarı sıfırlama + (7) servis hesabı ayrıştırma birlikte, 1.2.4 izlemesinden sonra ve 1.3.0 yüklemesinden önce; (6) depoyu gizli yapma önerildi (ortak kurallar belgesi uygulama depolarının gizli olmasını istiyor), Actions dakikası için emülatör testleri yalnız gerektiğinde; (9)(10) olduğu gibi kalsın. Sohbet araştırması: hedef API 37 Ağustos 2027'de zorunlu (Haziran 2027'ye kadar hazırlanmalı; Android 17 büyük ekranlarda yön/boyut kilidini kaldırıyor); Play katlanabilir/uyarlanabilir kalite şartları Nisan 2027.
- **28 Kasım 2026:** Denetim Aşama 1 raporu (Code): kritik yok; yüksek: 16 KB ölçümü eksik, yükleme anahtarının tek kopyası. Sahip onayı: 1, 3, 8, 11, 12 (küçük), 4 sonra; 5 ertelendi.
- **29 Kasım 2026:** Denetim 6. madde kararı değişti: depo **gizli yapılmayacak**. GitHub Free'de gizli depoda ortamlar/ortam gizli bilgileri yok sayılır, onaylayıcı zorunluluğu ve kural setleri çalışmaz (GitHub belgeleri) → release.yml ve ana dal koruması bozulurdu. Yerine: Code belgelerdeki altyapı ayrıntılarını temizleyecek (geçmiş yeniden yazılmadan) ve Deneme APK için seçenek önerecek. Not: ortak "Geliştirme ve Güvenlik Kuralları" belgesindeki "uygulama depoları gizli" maddesi Free planla çelişiyor → ekip yönetimi sohbetinde düzeltilmeli.
- **28 Kasım 2026:** Denetim Aşama 2 başladı (1.2.4 %100): 1, 3, 8, 11, 12 dalda. Kararlar: 2+7 birlikte 1.3.0 öncesi; 6 gizli yapılmıyor, belge temizliği; API 37 / Android 17 hazırlığı Mayıs 2027.
- **29 Kasım 2026:** Sohbet kontrolü — denetim 2. aşama dalı (claude/upbeat-turing-najevq, 7fbf3c8, CI başarılı): yalnız .github (ci/release/play-promote/play-listing/dependabot) ve tools/ (16 KB + sembol denetimi) değişti; oyun kodu, android/, pubspec değişmedi. Yeni eylem sabit sürümle, yazma yetkisi yalnız Deneme APK işinde. Uygun bulundu; birleştirme sahip onayında. Deneme APK için Sohbet önerisi: A (yalnız Actions artifact).
- **29 Kasım 2026:** Denetim 6. madde (dal `claude/upbeat-turing-najevq`, onay bekliyor): güncel belgelerden altyapı ayrıntıları çıkarıldı (Google Cloud proje adları, servis hesabı adı/adresi, anahtar kimliği parçaları, sertifika parmak izleri, test cihazı adı) — Git geçmişi yeniden yazılmadı; çıkarılan eşleme bilgisi sahipte/Sohbet'in özel notlarında tutulmalı. Deneme APK A seçeneği: herkese açık "Deneme APK" sürümü artık güncellenmiyor, APK yalnızca Actions artifact'ı.
- **29 Kasım 2026:** Sohbet kontrolü — 6. madde (07d9068 + 364da03, CI 13/13): güncel dosyalarda altyapı ayrıntısı kalmadığı tarandı; yalnız ci.yml, README, docs değişti, oyun kodu değişmedi. Sahip onayıyla main'e birleştirildi (364da03). Sahip eski "Deneme APK" sürümünü GitHub'dan sildi (Releases 0); `deneme-apk` etiketi bilerek bırakıldı (etiket silme yok). Sırada: 4. madde Lint (Code, onaylı).
- **29 Kasım 2026:** Çelişkili "geriye dönük v1.2.3 etiketi atılacak" maddesi kaldırıldı (v1.2.3'ten vazgeçildi, kayıt a80b605). Sahibin iş sırası: 1) Lint (sürüyor) 2) Dependabot Gradle önerileri 3) 1.2.5 (semboller + onaylı güncellemeler) 4) anahtar sıfırlama + servis hesabı ayrıştırma (zamanı sahip söyler) 5) 1.3.0 diller 6) Faz B (önce denetim). Ertelenen: denetim 5 (material_ui), API 37 / Android 17 (Mayıs 2027), 3 aylık denetim (~Şubat 2027).
- **29 Kasım 2026:** Sohbet — yazılı mağaza ekran görüntüleri (sahip onaylı tasarım; 4 dil × 6; yeni sıra: aşırı zor tahta başta, menü sonda; simge mavisi zemin, Readex Pro, başlık + alt satır). Dal `sohbet/magaza-yazili-gorseller` (657502c): ham ekranlar `store/screenshots-raw/`'a taşındı (silinmedi), yazılılar `store/screenshots/` (play_listing.py dry-run geçerli), üretici `store/captions/build.py`. Sahip kararı: deneme yok, herkese uygulanacak. Bekleyen: sahip onayıyla main + `play-listing.yml` (önce dry_run). Code'a iş: `tools/android/make-store-assets.py` çıktı yolu `store/screenshots-raw/` olmalı (birleştirmeden sonra).
