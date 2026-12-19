# Karar 16 — Sıralamada "Herkes / Arkadaşlar" ve sıralama adı (1.4.1)

CEO kararı: 19 Aralık 2026 (Arrowtile sohbeti). 27 Ocak "yeni özellik yok" kuralına CEO istisnası; 1.4.1'e otomatik katılımla (docs/31 karar 15) birlikte girer.
Metinler (8 dil, 9 anahtar): `docs/42-siralama-arkadaslar-metinleri.json`.

## 16a. İki grup: Herkes / Arkadaşlar

- Sıralama ekranının en üstünde iki seçenekli seçici: **Herkes** (varsayılan) | **Arkadaşlar**.
- Mevcut seçimler (Puan / En yüksek seviye, Bu hafta / Tüm zamanlar) iki grupta da aynen çalışır. Son seçilen grup cihazda hatırlanabilir (yalnız bir ayar; kişisel veri değil).
- Herkes = bugünkü davranış (`PlayerScope.global`), değişmez.
- Arkadaşlar = `PlayerScope.friendsOnly` (games_services 5.3.0'da var; Google: "social" tablo). Oyuncunun kendi satırı ("Senin sıran") arkadaş tablosunda da gösterilir (Code 16b doğrulamasında `friendsOnly` sonucunda oyuncunun kendisinin gelip gelmediğine bakar; gelmiyorsa kendi puanı mevcut çağrıyla ayrıca alınır).
- Katılım/giriş koşulları Herkes ile aynıdır (karar 15 değişmez). Katılmamış veya ayrılmış oyuncu Arkadaşlar'da da bugünkü katılma kartını görür.

## 16b. Arkadaş listesine izin (Google'ın onay penceresi)

- İzin durumu bilinmiyorsa veya izin yoksa önce bizim kartımız: `lbFriendsAskText` + `lbFriendsAskBtn`. Google onay penceresi **yalnızca bu düğmeye basınca** açılır; sekmeye dokunmak, açılış veya otomatik katılım onu açmaz.
- İzin verilirse tablo yüklenir. Reddedilirse `lbFriendsDenied` + `lbRetry` (yeniden düğmeye basmak gibi davranır). Ret kaydedilip oyuncu rahatsız edilmez; seçici Herkes'e kendiliğinden dönmez.
- İzin var, tabloda arkadaş yoksa: `lbFriendsEmpty` + `invBtn` (mevcut WhatsApp davet akışı).
- Tablonun altında `lbFriendsNote`.
- Son seçilen grup Arkadaşlar olarak hatırlanmışsa açılışta arkadaş yüklemesi ya da Google penceresi **tetiklenmez**; izin durumu bilinmiyorsa önce yalnız bizim kart gösterilir.
- İzin durumunu pencere açmadan öğrenmenin yolu yoksa kart her açılışta görünebilir (kabul); izin zaten verilmişse düğmeye basınca pencere çıkmadan tablo yüklenir.
- **Code doğrulaması (zorunlu, kod yazmadan önce):** games_services 5.3.0 `friendsOnly` yüklemesinde izin gerektiğinde ne oluyor (Google `FriendsResolutionRequiredException` / onay Intent'i)? Paket bunu kendisi gösteriyorsa düğme o çağrıyı tetikler; göstermiyorsa ve paket değişikliği ya da yerel Android kodu gerekiyorsa **dur, CEO'ya büyüklük ve risk bildir** (yeni paket/sürüm ayrı iş, kural "Paketler").

## 16c. Veri kuralları

- Arkadaş listesi ve arkadaş puanları **cihazda saklanmaz, önbelleğe alınmaz**: mevcut "çevrimdışı, son bilinen tablo" önbelleği yalnız Herkes grubu içindir. Çevrimdışıysa Arkadaşlar'da bugünkü çevrimdışı kartı gösterilir.
- Arkadaş adı/kimliği Crashlytics'e, Analytics'e ve loglara yazılmaz. Analytics'e en fazla "arkadaşlar sekmesi açıldı / izin verildi / reddedildi" gibi kişisiz sayaç gidebilir; o da onay varsa (mevcut kural).
- Yeni Android izni yok. Yeni paket yok (16b doğrulaması aksini gösterirse CEO'ya).

## 16d. Sıralama adı (takma ad) — A yolu

- Sıralamada görünen ad Google Play Games oyun adıdır; oyun bu adı değiştirmez, saklamaz, kendi takma ad sistemi/sunucusu yoktur (CEO 19 Aralık: A yolu; B = kendi sunucumuz reddedildi).
- Ayarlar'da sıralama bölümüne `lbNameChange` satırı. Dokununca pencere: başlık `lbNameChange`, metin `lbNameChangeText`, düğme `commonOk`. Mevcut `lbNameNote` notu kalır.
- Play Games profilini doğrudan açan **resmî** bir yol (paketteki çağrı veya Google'ın belgelenmiş Intent'i) varsa pencereye ikinci düğme olarak eklenebilir; yoksa yalnız metin. Belgelenmemiş Intent kullanılmaz. Ek düğme gerekirse metni Sohbet verir (yeni anahtar).
- Satır, oyuncu Play Games'e girmemişse de görünür (bilgi amaçlı).
- Ad değiştirme yolu (19 Aralık 2026, CEO Android'de doğruladı ve adını değiştirdi; Google yardım sayfası 2954594 ile aynı): Play Store → sağ üst profil resmi → Ayarlar > Genel > Play Games profili → ada dokun → Kaydet. Play Games profili Eylül 2025'ten beri Play Store'un içinde; ayrı Play Games uygulaması olmayabilir. tr dışındaki dillerde menü adları cihazda doğrulanmadı (Google'ın kendi çevirileri biraz farklı olabilir). Web yolu: play.google.com/games/profile.

## 16e. Testler (Code)

İzin ver / reddet / yeniden dene; boş arkadaş listesi; çevrimdışı; katılmamış ve ayrılmış oyuncu; AB/AEA (kart) yolu; grup seçiminin hatırlanması; arkadaş verisinin hiçbir kayda yazılmadığı (kayıt dosyası + önbellek denetimi); taşma 8 dil × 320x568 / 360x640 × yazı 1.3× (seçici, kart, ad penceresi; ar RTL).
CI ARB denetimi (`tools/flutter/check-arb.js`) bu 9 anahtarı docs/39'daki gibi `docs/42-siralama-arkadaslar-metinleri.json` ile karşılaştırmalı (`_` ile başlayan alanlar atlanır).
Telefonda denenmeli: Google onay penceresi, gerçek arkadaş tablosu (en az iki Play Games hesabı arkadaş olmalı), ad değiştirme yolunun Play Games'te gerçekten bu adımlarla olduğu.

## 16f. Aynı sürümde (Sohbet / CEO)

- Gizlilik politikası 3.6 (stüdyo sitesi, `sohbet/arrowtile-gizlilik-1-4-1` dalı): "Arkadaşlar tablosu için Google'ın onayıyla Play Games arkadaş listen yalnızca ekranda gösterilir; oyun onu saklamaz ve bize göndermez" cümlesi, 8 dil. Oyun içi `privacyPGames` aynı cümleyle (Code, Sohbet metniyle).
- Veri güvenliği formu: arkadaş listesi Google'dan cihaza gelir, cihazdan bize/üçüncü tarafa gönderilmez → beklenen: değişiklik yok. CEO 1.4.1 öncesi 2 dk kontrol (docs/40 §2 ile birlikte).
- KVKK görüşü: GM Yardımcısından bekleniyor (GM-313 madde 3, GM-322); otomatik katılımla birlikte değerlendirilir.
