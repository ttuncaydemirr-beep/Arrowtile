# Arrowtile — Uyumluluk ve güvenlik denetimi, Aşama 2 (1.4.0 Faz B yayın öncesi kod denetimi)

**Tarih:** 7 Aralık 2026 · **Yapan:** Claude Code denetim ekibi (denetim görevi: docs/30, aynen; kod yazan taraftan bağımsız) · **Kapsam:** Google Play Games Services (Sıralama), WhatsApp daveti, docs/31 kararları 1–14, docs/32 (Aşama 1) maddeleri.
**İncelenen commit:** `claude/faz-b` = `84e4de4` (yerel çalışma alanı HEAD'i ile `origin/claude/faz-b` aynıydı; karşılaştırma tabanı: `origin/main` `9ac97f0`, ortak atası `e27a6cb`). Değişiklik: 31 dosya, +3297 / −15 satır.
**Aşama 2 = yalnız inceleme ve rapor.** Hiçbir depo dosyası değiştirilmedi, commit/push/dal değişimi yapılmadı. (Testler çalışırken oluşan `analysis_options.yaml` değişikliği her seferinde geri alındı; çalışma alanı temiz.)

**Nasıl yapıldı:** Fark (`git diff origin/main...origin/claude/faz-b`) satır satır okundu; `games_services` 5.3.0 eklentisinin kendi Android kaynağı (`~/.pub-cache`) okunarak "ne zaman oyuncu kimliği/adı okunuyor" soruldu; yerel testler, çeviri doğrulayıcı ve analiz çalıştırıldı; CI çalıştırması (run 47717333419, 84e4de4) işleri ve günlükleri okundu; birleşik manifestteki izin listesi ana daldaki son başarılı çalıştırmayla karşılaştırıldı. Bu ortamda Android SDK/emülatör yok; Play Console'a erişim yok.

Etiketler: **test edildi** (bu oturumda çalıştırıldı) · **CI'da geçti** (GitHub Actions günlüğü) · **kod incelemesi** (yalnız okundu) · **telefonda denenmeli** · **doğrulanamadı**.

---

## Kısa sonuç

- 🔴 **Kritik sorun yok.** Yeni Android izni yok, gizli bilgi yok, versionCode değişmemiş, paket sabit, kayıt güvenliği korunuyor, reklam kuralları bozulmamış.
- 🟠 **Yüksek öncelikli 2 madde (yayından önce kapanmalı):**
  1. Oyun içi gizlilik metni (8 dil) Faz B'yi içermiyor ve artık yanlış bir cümle taşıyor ("oyun yalnız reklam, satın alma ve Firebase için internete bağlanır").
  2. Dal henüz 1.4.0 değil: `pubspec` hâlâ `1.3.0+18`, ayrıca dalda ana daldaki sürüm yazısı düzeltmesi yok (`AppInfo.version = '1.2.4'`).
- 🟡 12 küçük/orta madde (en önemlisi: katılım sırasında hesap kontrolünde küçük bir boşluk ve giriş başarısızsa kullanıcıya mesaj gösterilmemesi). Hiçbiri tek başına yayını durdurmaz.
- **Gerçek telefonda hiç denenmemiş kritik akışlar var** (giriş, puan gönderme, tablo, yayın/R8 sürümünde Play Games). Bunlar "telefonda denenmeli"; ayrıntı aşağıda.
- **Aşama 1'deki 🟠2–7 maddelerinin altısı kodda karşılanmış ve test edilmiş; yedincisi (gizlilik/veri formu, 🟠7) kısmen: kod ve Sohbet metni hazır, oyun içi metin eksik, form 1.4.0 gününe bekliyor.**
- **1.4.0 yayına hazır mı?** **Henüz hayır — ama kod tarafı büyük ölçüde hazır.** Ayrıntılı cevap en altta.

---

## ✅ Başarıyla tamamlanan kontroller

| Kontrol | Sonuç | Kanıt / durum |
|---|---|---|
| Flutter testleri (84e4de4) | **758/758 geçti** (Aşama 1'de 705; +53 yeni) | test edildi (yerel) + CI'da geçti (job "Flutter analiz, test ve deneme APK": "758 tests passed") |
| Kod analizi (flutter analyze) | 0 hata, 0 uyarı; 82 bilgi notu (Aşama 1'de 77; hepsi eski API "deprecated" notu) | test edildi |
| Çeviri doğrulayıcı (`check-arb.js`) | GEÇTİ: 307 anahtar × 8 dil, yer tutucular, i18n.js ve karar JSON'larıyla eşitlik | test edildi |
| CI çalıştırması 84e4de4 | **14/14 iş başarılı** (analiz+test, 4 deneme APK, web doğrulamaları, yayın APK'sı sahte Firebase ile, Lint, 6 emülatör testi) | CI'da geçti (jobs listesi `gh api` ile okundu) |
| Android Lint | 0 hata; 2 uyarı: Gradle 9.9.3 çıkmış, `play-services-games-v2` 22.1.0 çıkmış (bkz. 🟡) | CI'da geçti |
| **Birleşik manifestteki izinler** | **12 izin, ana dalla (run 47718582970) birebir aynı** — yeni izin yok. Liste: ACCESS_ADSERVICES_AD_ID/ATTRIBUTION/TOPICS, ACCESS_NETWORK_STATE, FOREGROUND_SERVICE, INTERNET, VIBRATE, WAKE_LOCK, com.android.vending.BILLING, `…DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`, BIND_GET_INSTALL_REFERRER_SERVICE, com.google.android.gms.permission.AD_ID | CI'da geçti (iki günlük karşılaştırıldı) |
| Elle yazılan manifest farkı | Yalnız 2 `meta-data` (APP_ID, SUPPRESS_GAME_PROFILE_CREATION); `<uses-permission>` ve `<queries>` değişmedi; yeni dışa açık bileşen eklenmedi | kod incelemesi |
| Emülatörde açılış/arka plan/onay/Firebase/reklam testleri (google_apis, API 34) | 6/6 geçti, açılışta çökme yok (Play Games başlatıcısı ilk kez derlemede) | CI'da geçti |
| `games_services` sabitliği | `pubspec.yaml`: `games_services: 5.3.0`, `games_services_platform_interface: 5.3.0` (^ yok); `pubspec.lock` aynı sürümler + sha256; 5.4.x alınmamış. `crypto: 3.0.8` da sabit (zaten geçişli bağımlılıktı) | kod incelemesi |
| versionCode | `pubspec.yaml` `1.3.0+18` değişmedi; `build.gradle.kts` sürümü Flutter'dan alıyor, elle sürüm yok | kod incelemesi (düşmedi; ama bkz. 🟠2: yükseltilmesi gerekiyor) |
| Paket adı / imza | `com.arrowtile.puzzle`, `signingConfigs` ve `.github/` değişmedi (fark yalnız `tools/flutter/check-arb.js` + Flutter dosyaları) | kod incelemesi |
| Depoda gizli bilgi | Farkta anahtar/şifre/keystore/google-services.json yok. `games.xml` içindeki proje kimliği ve tablo kimlikleri gizli değildir (docs/33'te belirtilmiş). | kod incelemesi (desen taraması + dosya adı taraması) |
| **Gizlilik: katılmadan hiçbir şey okunmuyor / gönderilmiyor (karar 10)** | Katılmamış oyuncuda yalnız `isAuthenticated` (evet/hayır; `MainActivity.kt` "pg" kanalı) çağrılıyor. `player()`, `submit`, `top`, `mine` yalnız `joined` iken çağrılıyor; `flush` ve `loadBoard` `!joined` ise hemen dönüyor. Testle de kanıtlı: katılmamış → `playerCalls == 0`, `submitted` boş, `topCalls` boş. Eklentinin oyuncu kimliğini okuyan yerleri (`Auth.signIn`, event kanalı `onListen`) yalnızca `GameAuth.signIn()` / `GameAuth.player` çağrılınca çalışıyor; uygulama bunları yalnızca katılma/doğrulama yolunda çağırıyor. | test edildi + kod incelemesi (eklenti kaynağı okundu) |
| Gizlilik: kimlik saklama (karar 13) | Oyuncu kimliği hiçbir yere yazılmıyor; kayıtta yalnız `SHA-256(tuz + kimlik)` (tuz: `Random.secure`, 32 bayt). Hash/ad loglara, Crashlytics'e, telemetriye gitmiyor (Faz B'de telemetri/diag çağrısı yok). | test edildi (`leaderboard_core_test`, `leaderboard_flow_test`) + kod incelemesi |
| "Sıralamadan ayrıl" (karar 12) | Gönderimi durdurur, `acct` silinir, yerel puan korunur, yeniden katılınabilir; "Çıkış yap" yok; onay penceresi + yönetim notu | test edildi |
| Haftalık sıfırlama (karar 11) | Pazar 07:00 UTC; geri sayım üç biçim. Google belgesi bu oturumda yeniden okundu: "Weekly leaderboards reset at midnight between Saturday and Sunday … UTC-7 … all year long" → Pazar 07:00 UTC doğru. Ay/yıl geçişi, saniye sınırı testli. | test edildi + belge okundu (developer.android.com/games/pgs/leaderboards) |
| İnternetsiz kuyruk (karar 13) | Hafta etiketi var; hafta geçtiyse haftalık puan atlanıyor, toplam + en yüksek seviye gönderiliyor. Bozuk/eksik kayıt alanları tek tek onarılıyor, oyun çökmüyor. | test edildi |
| **Önceki denetimin iki hatası (kendim yeniden baktım)** | (a) *Gönderim sırasında gelen puan:* `_awardGen` sayacı; gönderim bitince sayaç değiştiyse `dirty` temizlenmiyor ve `flush()` yeniden çalışıyor → kayıp yok (testli, satır 153). (b) *Oturum içi hesap değişimi:* her uygulamaya dönüşte (`onAppResumed` → `lb.refresh()`) katılmış oyuncuda hesap yeniden doğrulanıyor; farklıysa `changedName` set ediliyor, gönderim ve tablo yükleme duruyor, soru çıkıyor (testli, satır 176). İkisi de doğru çalışıyor; bir küçük boşluk için bkz. 🟡1. | test edildi + kod incelemesi |
| Kayıt güvenliği (yıldız/ilerleme asla sıfırlanmaz) | Sıralama durumu **ayrı anahtarda** (`arrowtile.lb.v1`); ana kayıt şeması değişmedi; yeni kod yıldızlara yalnız okuyor. "1.3.0 kaydıyla açılış: yıldız, kilit, jeton aynı; ana kayıt biçimi aynı" testi geçti. `resetAll()` yalnız oyuncunun kendi "İlerlemeyi sıfırla" eylemi; o da yıldızı zaten sıfırlıyordu (eski davranış), yeni kod yalnız yerel puanı da sıfırlıyor. Yedek kodu içe aktarmada toplam yıldızlardan yeniden hesaplanıyor. | test edildi |
| Puan kuralları (kararlar 2, 6, 7, 8) | Taban × yıldız; tekrarda yalnız fark; rahat modda yarısı (aşağı yuvarlama); günlük bulmaca `finishDaily` yolunda → `lb.award` çağrılmıyor. | test edildi |
| Reklam kuralları | `game_screen.dart`/`app_controller.dart` farkında reklam sayacı, `mon.onLevelComplete`, seviye ortası kuralı değişmedi (yalnız puan satırı eklendi). Sıralama ekranında banner yok. Banner ≥16 dp boşluk testi yeni menü satırıyla da geçti (menü, 360×640, tr/en/ar, yazı ×1.0 ve ×1.3: en az 16,0 dp). Reklam kural testleri (ads_rules, late_ad, no_other_show) 758 içinde geçti. Gerçek reklam davranışı telefonda denenmeli. | test edildi (mantık/düzen) |
| Renk kuralı (sarı + lacivert yan yana yok) | Farkta elle yazılmış renk yok (`Color(`/`0x…`/`#…` taraması boş); yalnızca `design/colors.json` jetonları (`pal.*`) kullanılıyor; vurgu rengi turkuaz, tahta kömür/krem; sarı yalnız mevcut yıldız/jeton simgelerinde. Yeni ekran/pencere kontrast notları kodda (4,5:1) belirtilmiş. | kod incelemesi (gerçek ekranda göz kontrolü telefonda) |
| Davet (karar 4, 9) | WhatsApp'a doğrudan `setPackage("com.whatsapp")`; yoksa genel paylaşım; kurulu mu diye **sorulmuyor** → `<queries>` gerekmedi; kişi listesine erişim yok; mesajda yalnız seviye no + mağaza bağlantısı; ödül yok | kod incelemesi + test edildi (mesaj biçimi) |
| Ağ | Yalnız HTTPS (`usesCleartextTraffic=false` değişmedi); uygulamanın kendi sunucusu yok; yeni WebView yok | kod incelemesi |
| Taşma / yazı tipi (8 dil, 320×568, yazı ×1.3) Sıralama ekranı | Geçti (ru, ar dahil) | test edildi |
| R8 (yayın küçültmesi) ile eklenti | Eklentinin `consumerProguardFiles` kuralı model sınıflarının alanlarını koruyor (Gson); yayın APK'sı CI'da derlendi | kod incelemesi + CI'da derlendi (çalışması telefonda denenmeli) |

---

## 🔴 Kritik sorunlar

Yok.

---

## 🟠 Yüksek öncelikli sorunlar

**🟠1. Oyun içi gizlilik metni Faz B'yi anlatmıyor; bir cümle artık yanlış.** (kod incelemesi)
- `flutter/arrowtile/lib/l10n/app_*.arb` → `privacyPData` şunu diyor: "Reklamlar, satın alımlar ve Firebase hizmetleri dışında oyun internete bağlanmaz." (tr/en ve diğer 6 dilde aynı anlam). Faz B ile oyun Google Play Games'e bağlanıyor (isteğe bağlı).
- Oyun içi metinde Play Games adı/kimliği/puanlar, görünürlük, silme yolu (Google hesabı/Play Games ayarları) ve davet (3.6 / 3.7 karşılığı) **yok**. `AppInfo.privacyUpdated` hâlâ `2026-11-28` (`ads_config.dart:75`). Ayarlar'daki kısa `settingsPrivacy` metni de Play Games'ten söz etmiyor.
- CLAUDE.md kural 13 + docs/32 ("uygulama içi gizlilik metni siteyle aynı tarih ve içerikte olmalı"). Stüdyo sitesindeki taslak ayrı depoda/dalda (`sohbet/arrowtile-gizlilik-faz-b`): **bu denetimde okunamadı → doğrulanamadı.**
- **Öneri:** Sohbet'in 3.6/3.7 metni 8 dilde ARB'ye taşınsın (+ `privacyPData`'daki "internete bağlanmaz" cümlesi düzeltilsin, `settingsPrivacy` kontrol edilsin), `privacyUpdated` ve web `privacy.js` aynı yeni tarihe çekilsin, `privacy_layout_test` (taşma) yeniden çalışsın. Yayın günü site ile aynı gün.

**🟠2. Dal 1.4.0 sürümüne hazır değil; ana daldaki sürüm yazısı düzeltmesi dalda yok.** (kod incelemesi + CI günlüğü)
- `flutter/arrowtile/pubspec.yaml:6` hâlâ `version: 1.3.0+18` (yayındaki 1.3.0 ile aynı). Play aynı versionCode'u kabul etmez; **1.4.0'ın versionCode'u 19 veya üstü olmalı** (kural 12: asla düşmez).
- `lib/config/ads_config.dart:73` dalda `AppInfo.version = '1.2.4'` (Aşama 1 🟠1'in sorunu). Düzeltme ana dalda var (`'1.3.0'` + `test/app_version_test.dart`), ama `claude/faz-b` ortak atası `e27a6cb` düzeltmeden önce; birleştirilmeden yayına giderse Ayarlar/destek e-postası/tanılama yine eski sürümü yazar. Ana dalın dala alınması (veya dalın ana dalla birleşmesi sırasında) `app_version_test` sürüm yükseltmesinde `AppInfo.version`'ı da 1.4.0 yapmaya zorlayacak.
- Sürüm numarası ve etiket her zaman Code oturumunun işidir (kural 14, iş bölümü). Henüz yapılmamış; hata değil ama **yayın öncesi zorunlu adım**.
- **Öneri:** Aynı Code oturumunda: ana dalı dala al → `1.4.0+19` → `AppInfo.version = '1.4.0'` → test/CI → sahip onayı → birleştirme → yayın akışı → `v1.4.0` etiketi.

---

## 🟡 İyileştirme önerileri ve küçük bulgular

1. **Hesap kontrolünde küçük boşluk (kod incelemesi; olasılık düşük).** `leaderboard_controller.dart:94-105`: `_verifyAccount()` içinde `api.player()` `null` dönerse (zaman aşımı / hata) önceki `playerName` silinmiyor; `flush()` kapısı (`:205`) `playerName == null` diye kontrol ettiği için eski hesap adı "doğrulanmış" sayılıp puan gönderilebilir. Pratikte hesap değişimi + `player()` hatası + internet bağlantısı aynı anda gerekir (puan gönderimi de ağ ister), ama karar 13'ün "doğrulanmadan gönderme" ilkesini tam sağlamak için `p == null` iken `playerName = null` yapılmalı. Test eklenmeli.
2. **Giriş başarısızsa kullanıcıya mesaj yok (Aşama 1 önerisi karşılanmadı).** `leaderboard_screen.dart:75-86` (`joinLeaderboard`) başarısız girişte hiçbir şey göstermiyor; `lb.join()` yalnız `false` dönüyor. Google Play hizmetleri olmayan cihazlarda, profil oluşturma kapalıyken Play Games profili olmayan hesaplarda veya iptalde düğmeye basınca "hiçbir şey olmuyor" izlenimi doğar. Ayrıca tablo satırı yokken boş durum metni yok. docs/32: "sakin bir mesaj gerekir". Öneri: 1 yeni metin (ör. "Şu an giriş yapılamadı, daha sonra tekrar dene"), 8 dilde.
3. **Yedek kodu içe aktarımı gönderim sırasında gelirse bayrak kaybolabilir (kod incelemesi).** `leaderboard_controller.dart:258-264` `onBackupImported()` `_awardGen`'i artırmıyor; o anda süren bir `flush()` bitince `dirty` temizlenir ve aktarılan yeni toplam bir sonraki puana kadar gönderilmez. Zarar: sıralamada gecikme (kayıp veri yok). Öneri: `_awardGen++`.
4. **Eklenti, profil resmini ve diğer oyuncuların resimlerini de indiriyor (kod incelemesi, eklenti kaynağı: `Auth.kt`, `Leaderboards.kt`, `AppImageLoader.kt`).** Giriş/oyuncu akışında oyuncunun kendi resmi, tablo yüklemesinde ilk 20 oyuncunun resmi Google'ın ImageManager'ıyla çekilip bellekte base64 PNG'ye çevriliyor; uygulama bunları **göstermiyor, saklamıyor, göndermiyor** (Dart yalnız ad/kimlik/puan alıyor). Gizlilik: Arrowtile kendi sunucusuna bir şey göndermiyor, yani "toplama" tanımına girmiyor — yine de Sohbet veri güvenliği formunda "Fotoğraflar" gerekmediğini teyit etsin (doğrulanamadı). Performans: düşük donanımlı telefonda Sıralama'nın ilk açılışı bu yüzden biraz yavaş olabilir (telefonda denenmeli). docs/32'deki "profil resmi kapatılabilir" notu bu eklenti sürümünde Dart tarafından kapatılamıyor.
5. **Sahibin kişisel e-postası herkese açık depoda.** `docs/33-play-games-kurulum.md:22` (zaten ana dalda): test kullanıcısı olarak kişisel Gmail adresi yazılı. Depo herkese açık. Gizli anahtar değil ama kişisel veri (spam/oltalama riski); destek adresi için kişisel adresten kaçınma kararıyla da çelişiyor. Öneri: adres belgeden çıkarılsın ("sahibin test hesabı" yazılsın). Geçmişi yeniden yazmak yasak (CLAUDE.md); yalnız güncel dosyadan kaldırılır, geçmişte kalır. Bu raporda adres tekrarlanmadı; yeri `docs/33-play-games-kurulum.md:22`.
6. **Ayarlar durum satırı tutarsız olabilir.** `settings_screen.dart:367`: katılmış ama ad henüz doğrulanmamış (açılışta birkaç saniye) ya da "farklı hesap" bekleyen oyuncuda satır "giriş yapılmadı" diyor, altında "Sıralamadan ayrıl" görünüyor. Küçük metin/durum uyumsuzluğu.
7. **Birleşik manifestte bileşenler (exported) doğrulanamadı.** CI yalnız izinleri yazdırıyor. Play Games SDK'sının eklediği sağlayıcı/servislerin `exported` durumunu görmek için CI'da "birleşik manifest bileşen listesi" adımı öneriliyor (Aşama 1'de de öneriydi).
8. **`play-services-games-v2` 22.1.0 çıkmış (Lint uyarısı).** Sabit 21.0.0, `games_services` 5.3.0'ın kullandığıyla aynı (uyumlu). Yükseltme ayrı iş olarak test edilsin; şimdi dokunulmasın. `games_services` 5.4.x de bilerek alınmamış.
9. **Sıralamada eşit sıra (kod incelemesi, doğrulanamadı).** `leaderboard_screen.dart:525`: "bu satır benim" kararı yalnız `rank` eşitliğine bakıyor; iki oyuncu aynı sırada görünürse başkasının satırı "Sen (ad)" yazabilir. Play Games sıralamayı eşitlikte ayırıyorsa sorun yok; belge bulunamadı. Güvenli olan: ad/puan eşitliği de kontrol etmek.
10. **`forceRefresh: true` her tablo açılışında (`play_games_service.dart:109`).** Play Games istek kotasına dikkat; her sekme yalnız ilk açılışta yüklendiği için risk düşük. Kota davranışı doğrulanamadı.
11. **Yerel yardımcı kanal zaman aşımsız (`play_games_service.dart:67`).** `isAuthenticated` yerel görev normalde hep sonuçlanır; sonuçlanmazsa Sıralama ekranı "Yükleniyor"da kalabilir (giriş kartı yine de görünür). Teorik; savunma için kısa zaman aşımı eklenebilir.
12. **Çeviri onayı.** `docs/31-fazb-ek-metinler.json` (çevrimdışı notu + ekran okuyucu satır okunuşu, 7 dil) "Code taslağıdır; yayından önce Sohbet kontrol etmeli" diyor. Sohbet kontrolü yapılmadıysa yayından önce yapılmalı. Ayrıca katılma kartı metni (`lbJoinText`) görünürlüğü (adının diğer oyunculara görünebileceği) söylemiyor; Google'ın giriş penceresi bunu gösteriyor, ama gizlilik 3.6 mutlaka söylemeli.

**Performans (Aşama 1 notları değişmedi):** Faz B oyun döngüsüne dokunmuyor. Her uygulamaya dönüşte bir `isAuthenticated` + (katılmışsa) bir `player()` çağrısı yapılıyor; seviye sonunda en çok 3 küçük gönderim. Sıralama ekranındaki 30 sn'lik sayaç ekran kapanınca iptal ediliyor. Gerçek cihaz ölçümü yok → telefonda denenmeli. Bağımlılık güvenlik taraması (OSV): bu ortamdan erişilemedi → **doğrulanamadı** (`games_services`, `play-services-games-v2`, `gson`).

---

## 🔧 Yapılan kod düzeltmeleri

Yok (Aşama 2: yalnız inceleme).

---

## Aşama 1 maddelerinin durumu

| docs/32 maddesi | Faz B kodunda karşılığı | Durum | Etiket |
|---|---|---|---|
| 🟠1 Uygulama içi sürüm numarası 1.2.4 | Ana dalda düzeltildi (`'1.3.0'` + test); **dalda yok**, 1.4.0'a yükseltilmedi | ⚠️ yayın öncesi kapanmalı (bkz. 🟠2) | kod incelemesi |
| 🟠2 Otomatik giriş docs/31 ile çelişiyor | Sahip kararı 10 ile değişti: `PlayGamesInitProvider` **kaldırılmadı** (sessiz giriş Google'ın standart davranışı); profil oluşturma penceresi kapalı (`SUPPRESS_GAME_PROFILE_CREATION`); katılmadan ad/kimlik okunmuyor, puan gönderilmiyor, tablo yüklenmiyor | ✅ karara uygun uygulanmış. Açıkta kalan: sessiz girişte Google'ın kendi "hoş geldin" bildirimi çıkıyor mu? | test edildi (davranış) + telefonda denenmeli (Google bildirimi, profilsiz hesap) |
| 🟠3 "Çıkış" yok → "Sıralamadan ayrıl" | `lb.leave()`, onay penceresi, `lb.manage_note`, Ayarlar'da "Çıkış yap" yok | ✅ | test edildi |
| 🟠4 Haftalık sıfırlama saati yanlış | `lbWeekStart` Pazar 07:00 UTC; geri sayım 3 biçim; `lb.week_note` kaldırıldı; Google belgesi yeniden doğrulandı | ✅ | test edildi + belge okundu |
| 🟠5 Kuyruktaki eski haftanın puanı | `dirtyWeek` etiketi; hafta geçtiyse haftalık atlanıyor | ✅ | test edildi |
| 🟠6 Yedekten dönüş / başka hesap | Tuzlu SHA-256 özeti; kimlik saklanmıyor; her dönüşte doğrulama; farklı hesapta gönderim durur, soru çıkar, "Şimdi değil" seçimi sıfırlar | ✅ (küçük boşluk: 🟡1) | test edildi |
| 🟠7 Gizlilik politikası + veri güvenliği formu aynı sürümde | Stüdyo sitesi taslağı ayrı dalda (doğrulanamadı); **oyun içi metin güncellenmemiş**; form 1.4.0 günü sahip | ⚠️ kısmen (bkz. 🟠1) | kod incelemesi / doğrulanamadı |
| Paket `games_services` 5.3.0 sabit | `pubspec.yaml` + `pubspec.lock` sabit | ✅ | kod incelemesi |
| Yeni Android izni yok | Birleşik manifestte 12 izin, ana dalla aynı | ✅ | CI'da geçti |
| WhatsApp için yeni paket/`<queries>` yok | Uygulandı | ✅ | kod incelemesi |
| Eski kayıt güvenliği + geçiş testi + "geçmiş puan" bayrağı | Ayrı anahtar `arrowtile.lb.v1`; `init` bayrağı; 1.3.0 kaydıyla açılış testi | ✅ | test edildi |
| Geçmiş puan: rahat mod bilinmiyorsa tam puan | `lbHistoricalTotal` tam puan sayıyor | ✅ | test edildi |
| Hile koruması sınırları | Kodda `kLbMax*` Play Console'daki (sahip onaylı 1–5.000.000 / 1–200.000.000 / 1–999.999) sınırlarla aynı | ✅ | kod incelemesi (Play Console tarafı: doğrulanamadı) |
| Boş durum metni | Yalnız "ilk seviyeni bitir" ipucu; hiç satır yokken ayrı metin yok | 🟡 kısmen | kod incelemesi |
| Google Play hizmetleri olmayan cihaz için sakin mesaj | Yok (giriş başarısızsa sessiz) | 🟡 karşılanmadı (🟡2) | kod incelemesi |
| Yazı tipi / taşma testleri (Arapça, Rusça vb.) | 8 dilde 320×568 ×1.3 testleri eklenmiş | ✅ | test edildi |
| Öneri: CI'da birleşik manifest raporu | İzin listesi raporlanıyor (Lint işinde) | ✅ izinler / 🟡 bileşenler (🟡7) | CI'da geçti |
| Öneri: bağımlılık güvenlik taraması | Yapılmadı / ağ engeli | ⚠️ | doğrulanamadı |
| Reklam kuralları değişmez; Sıralama'ya banner yok | Korunmuş | ✅ | test edildi (mantık) |
| Veri formu: Ad + Kullanıcı kimlikleri + Uygulama etkinliği, "paylaşılıyor" | Form 1.4.0 günü sahip | bekliyor | doğrulanamadı |

---

## 📱 Android uyumluluk ve 🏪 Google Play durumu

- compileSdk **36**, targetSdk **36**, minSdk **24** değişmedi (`build.gradle.kts`); yeni bağımlılık `play-services-games-v2:21.0.0` (eklentiyle aynı sürüm) uygulama modülüne de eklenmiş. Derleme, Lint, emülatör açılışı CI'da geçti. 16 KB/64-bit/AAB/imza durumu Aşama 1'den farklı değil (bu fark onlara dokunmuyor).
- İzin: yeni yok. Dışa açık bileşen: elle eklenen yok; kütüphanelerin bileşenleri **doğrulanamadı** (🟡7).
- Yedekleme: `FlutterSharedPreferences.xml` tüm dosyası yedekleniyor → yeni `arrowtile.lb.v1` (katılım bayrağı, tuz, hesap özeti, yerel puanlar) da yedeğe giriyor. Bu karar 13'ün tasarımıdır (aynı hesap yeni telefonda tanınır). Sonuç: yedekten dönen oyuncu aynı Google hesabıyla "katılmış" görünür; farklı hesapta sorulur. Telefonda denenmeli.
- Play Console (erişim yok → hepsi **doğrulanamadı**): veri güvenliği formu, Play Games "Yayınla", OAuth "Üretimde" durumu, tablo çevirileri/simgeleri. Aşağıda "Elle yapılacaklar".

## 🛡️ Güvenlik değerlendirmesi

Gizlilik mimarisi (katılmadan okuma/gönderme yok, kimlik özetli saklama, loglara yazmama) kodda ve testlerde doğru. Kayıt güvenliği korunuyor. Gizli bilgi yok. Açıkta kalanlar: oyun içi gizlilik metni (🟠1), küçük hesap kontrolü boşluğu (🟡1), kişisel e-posta (🟡5), bağımlılık taraması (doğrulanamadı).

---

## 📋 Play Console / Google Cloud'da elle yapılacaklar (sahip, Sohbet rehberliğinde; hiçbiri bu denetimde doğrulanamadı)

1. **Play Games ayarlarını yayınla** (docs/33 G-1): Yapılandırma > Yayınlama; tablo simgeleri zorunlu çıkarsa tamamla; **üretime en az 2 saat önce** (ideal: önceki gün).
2. **Veri güvenliği formu** (karar 14): Kişisel bilgiler > Ad; Kullanıcı kimlikleri; Uygulama etkinliği (puanlar) — toplanıyor, isteğe bağlı, uygulama işlevselliği, **paylaşılıyor**. Not: sessiz giriş (Google SDK'sı) her oyuncuda çalışıyor, ama Arrowtile katılmadan hiçbir şey okumuyor; "isteğe bağlı" beyanı bu yüzden doğru. Play Games için ayrı beyan gerekip gerekmediğini Sohbet Play Console'da teyit etsin; "Fotoğraflar" gerekmediğini de (🟡4).
3. **Gizlilik politikası (stüdyo sitesi) 3.6/3.7** aynı gün yayında olsun (dal `sohbet/arrowtile-gizlilik-faz-b`) ve oyun içi metinle **aynı tarih/içerik** (bkz. 🟠1).
4. **OAuth onay ekranı "Üretimde"** durumu ve 3 Android kimlik bilgisi (uygulama imzalama, önceki imzalama, yükleme anahtarı) docs/33'teki gibi duruyor mu; yeni uygulama imzalama anahtarı yükseltmesi sonrası SHA-1'ler güncel mi.
5. **Test kanalları:** 1.4.0'ı önce `internal` + `alpha`'ya yükle; test kullanıcısı hesabıyla (Play'den kurulan sürüm = uygulama imzalama kimliği) denemeler yapılsın.
6. **Kademeli yayın:** ilk aşama **en fazla %20** — üretim ekranında oranı elle yaz (varsayılan %100 gelir).
7. **Yayın sonrası:** Android Vitals/Crashlytics ve yorumlar (kural 16); Play Console "Uygulama paketi gezgini"nde 1.4.0'ın izin listesini (13 izin beklenir) ve hedef API/16 KB satırlarını kontrol et.
8. Play Games tablo simgeleri (3 adet, isteğe bağlı; Sohbet) ve tablo adı çevirilerinin 7 dilde girildiği (docs/33 kaydı: girildi) bir kez gözle doğrulansın.

## 📱 Telefonda denenmesi gerekenler (gerçek cihaz; hiçbiri bu denetimde yapılamadı)

Yayın (R8) sürümüyle, Play'den (iç test) kurulmuş paketle:
1. **Açılış:** Hiçbir pencere/ad göstermeden açılıyor mu? Google'ın kendi "hoş geldin/giriş yapıldı" bildirimi (sessiz giriş) çıkıyor mu, çıkıyorsa kabul edilebilir mi? Yeni hesap / Play Games profili olmayan hesapla da dene.
2. **Katıl:** sessiz giriş varken doğrudan katılıyor mu; yokken Google giriş penceresi açılıyor mu; iptalde ne oluyor (bkz. 🟡2).
3. **Puan gönderme:** seviye bitir → Sıralama'da puan ve sıra güncelleniyor mu; Bu hafta / Tüm zamanlar / En yüksek seviye sekmeleri.
4. **İnternetsiz kuyruk:** uçak modunda seviye bitir → Sıralama "çevrimdışı" kartı; internet gelince gönderim.
5. **Sıralamadan ayrıl / yeniden katıl;** ayrıldıktan sonra puan gönderilmediğini başka hesapla tablodan doğrula.
6. **Hesap değişimi:** Play Games'te başka hesaba geç → uygulamaya dön → "Farklı bir Play Games hesabı" penceresi; "Şimdi değil" → puan gönderilmiyor.
7. **Yedekten dönüş:** yeni/silinip kurulan telefonda aynı ve farklı Google hesabıyla.
8. **Google Play hizmetleri olmayan cihaz** (varsa): uygulama çökmüyor, oyun normal oynanıyor.
9. **Davet:** WhatsApp kuruluyken doğrudan WhatsApp, kurulu değilken genel paylaşım penceresi; mesaj biçimi.
10. **Sıralama ekranı:** uzun/Arapça/emoji oyuncu adları, ilk 20 dışındaki "Sen" satırı, TalkBack okunuşu, koyu tema ve yüksek kontrast; Sıralama ilk açılış hızı (avatar indirmeleri, 🟡4).
11. **Reklam:** seviye ortasında reklam yok; menüde banner ile yeni "Sıralama | Davet et" satırı çakışmıyor (gerçek reklamla).

---

## Yeni sürüme hazır mı?

**Henüz hayır. Kod tarafı güçlü ve gizlilik/kayıt güvenliği açısından kritik bir engel yok; ama yayından önce şunlar kapanmalı:**

1. 🟠1 Oyun içi gizlilik metni (8 dil) + tarih, stüdyo sitesiyle aynı içerik ve aynı gün (kural 13).
2. 🟠2 Ana dalı dala al, sürümü **1.4.0 / versionCode 19+** yap, `AppInfo.version = '1.4.0'`, CI yeşil, `v1.4.0` etiketi (Code).
3. Telefon testleri (yukarıdaki liste; özellikle 1–6): özellikle yayın (R8) sürümünde gerçek Play Games akışı hiç çalıştırılmadı. Test edilmemiş bir özellik "çalışıyor" diye raporlanamaz (kural 10).
4. Play Console: Play Games "Yayınla" (üretimden ≥2 saat önce), veri güvenliği formu aynı gün, kademeli yayın ≤%20.
5. Önerilen ama bloke etmeyen: 🟡1, 🟡2, 🟡5 (küçük, aynı dalda yapılabilir); 🟡 kalanı sonraya.

Bunlar tamamlanıp telefon testleri temiz geçerse yayın için teknik engel kalmaz. Birleştirme ve yayın yalnız Tuncay'ın açık "birleştir" ve yayın onayıyla yapılır; bu denetimi yapanlar kodu değiştirmedi ve birleştirmedi.
