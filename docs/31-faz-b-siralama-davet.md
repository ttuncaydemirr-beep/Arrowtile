# Faz B — Sıralama (Google Play Games) ve arkadaş daveti

Durum: **web önizlemesi sahip onaylı (30 Kasım 2026)**; denetim sonrası kararlar 10–14 sahip onaylı (6 Aralık 2026), `game/` (dal `sohbet/fazb-onizleme`). Flutter'a taşıma: Code, Ocak 2027, 1.3.0'dan sonra.
Kaynak kararlar: docs/17 (09.11.2026) + bu belgedeki 30.11.2026 kararları.

## 1. Sahip kararları

| # | Karar | Tarih |
|---|---|---|
| 1 | Sıralama altyapısı Google Play Games Services lider tabloları (kendi sunucumuz yok). Giriş isteğe bağlı; oyun internetsiz oynanmaya devam eder. | 09.11 |
| 2 | Puan = kademe tabanı × yıldız (1–3). Taban: Kolay 100, Orta 150, Zor 200, Aşırı zor 300 (`Store.tierOfLevel`). | 09.11 |
| 3 | Varsayılan görünüm **Bu hafta** (Pazar 07:00 UTC'de sıfırlanır, bkz. karar 11); **Tüm zamanlar** görünümü de var; ayrı sekme **En yüksek seviye**. | 09.11 |
| 4 | Davet yalnızca WhatsApp (yoksa genel paylaşım sayfası), **ödülsüz**, mağaza bağlantılı. | 09.11 |
| 5 | Ana menüde **Sıralama** + **Davet et** düğmeleri (Harita/Mağaza'nın altında 2'li satır). Davet ayrıca Sıralama ekranında ve Ayarlar'da. | 30.11 |
| 6 | **Rahat modda puanın yarısı** (jetonla aynı kural, aşağı yuvarlanır). | 30.11 |
| 7 | **Günlük bulmaca sıralamaya puan vermez** (seri ve kupalar ayrı). | 30.11 |
| 8 | **Tekrar oynamada yalnızca fark:** seviye daha çok yıldızla yeniden bitirilirse `puan(yeni) − puan(eski)` eklenir; aynı yıldızla tekrar 0. | 30.11 |
| 9 | Davet mesajında oyuncunun seviyesi yazar ("…şu an Seviye {n}'deyim…"); hiç seviye bitirmemişse genel mesaj. | 30.11 |
| 10 | **Giriş "yumuşak yol":** Play Games'in açılıştaki sessiz girişi (Google'ın standart davranışı) **kalır**; profil oluşturma penceresi kapatılır (`SUPPRESS_GAME_PROFILE_CREATION`). Oyuncu adı gösterilmez, oyuncu kimliği alınmaz ve **puan gönderilmez**; bunlar ancak oyuncu "Sıralamaya katıl"a bastıktan sonra başlar. (İstisna: daha önce katılmış oyuncuda kimlik yalnızca karar 13'teki hesap karşılaştırması için okunur; katılmamış oyuncuda hiç okunmaz.) Otomatik başlatıcı (`PlayGamesInitProvider`) kaldırılmaz. (Denetim docs/32 🟠2'deki "tamamen kapat" önerisi yerine.) | 06.12 |
| 11 | **Haftalık sıfırlama geri sayımla gösterilir:** "Yeni haftaya 2 g 5 sa" (1 günden az kalınca saat + dakika, 1 saatten az kalınca yalnız dakika). Sabit gün/saat metni (`lb.week_note`) kaldırılır. Hafta sınırı Play Games'inkiyle aynı: **Pazar 07:00 UTC** (Cumartesi→Pazar gece yarısı UTC-7; Türkiye'de Pazar 10:00). Kaynak: developer.android.com/games/pgs/leaderboards — UTC-7 "yıl boyu" sabit, yaz saatiyle kaymaz (6 Aralık 2026'da okundu). Üç biçim: 1 gün ve üstü `lb.week_reset` ("2 g 5 sa"), 1 günden az `lb.week_reset_soon` ("5 sa 12 dk"), 1 saatten az `lb.week_reset_min` ("12 dk"). Geri sayım cihaz saatinden bu sınıra göre hesaplanır. | 06.12 |
| 12 | **"Çıkış" yerine "Sıralamadan ayrıl":** puan göndermeyi durdurur, onay penceresi sorar; altta "Play Games hesabını telefonun Google ayarlarından yönetebilirsin" notu. Daha önce gönderilen puanlar Play Games'te kalır; oyuncu istediği an yeniden katılır. | 06.12 |
| 13 | **İnternetsiz kuyruk:** her bekleyen puan kaydına hafta etiketi konur; gönderilirken hafta geçmişse haftalık puan gönderilmez (toplam puan ve en yüksek seviye gönderilir). **Yedekten dönüş / başka hesap:** oyuncu kimliği düz hâliyle saklanmaz; yerelde yalnızca karşılaştırma için tuzlu tek yönlü özeti (ör. SHA-256) tutulur, özet başka yere gönderilmez ve Crashlytics/loglara yazılmaz (gizlilik 3.6'da belirtilir). Farklı bir hesap görülürse seçim sıfırlanır, kuyruk o hesaba gönderilmez ve oyuncuya yeniden sorulur ("Farklı bir Play Games hesabı" penceresi). | 06.12 |
| 14 | **Veri güvenliği formu temkinli yol:** Ad (oyuncu adı), Kullanıcı kimlikleri (oyuncu kimliği) ve Uygulama etkinliği (puanlar) — toplanıyor, isteğe bağlı, amaç uygulama işlevselliği, **paylaşılıyor** işaretli. Form 1.4.0 günü sahip tarafından, Sohbet adımlarıyla doldurulur. | 06.12 |
| 15 | **Otomatik katılım (1.4.1; karar 10'un "puan ancak 'Sıralamaya katıl'dan sonra" kısmının yerine geçer):** Neden: kartla yalnız 2–3 oyuncu katıldı. (a) Play Games sessiz girişi başarılı **ve** bölge kısıtlı değilse (bkz. d) oyuncu kendiliğinden katılır (`join` ile aynı yol: hesap özeti `acct` yazılır, `dirty` ile mevcut toplam puan + en yüksek seviye gönderilir). Ayarlar'daki kartla ayrılıp yeniden katılmak da bugünkü gibi mevcut toplamları gönderir. **Otomatik yol `signIn()` çağırmaz** (giriş penceresi açılmamalı): yalnız `ready` (sessiz giriş başarılı) ise `api.player()` + `acct` yazma kısmını kullanır; ayrı fonksiyon veya parametre. `optedOut=false` yapma işi yalnız elle katılımda olur, otomatikte olmaz. 1.4.0'da kartta "Şimdi değil" diyenler kayıtta hiç katılmamışla aynıdır ve otomatik eklenir (amaçlanan). (b) Tek seferlik pencere (`lbAutoTitle`/`lbAutoText` + `commonOk`/`menuSettings`) yalnız otomatik katılımdan sonra, ana menüde bir kez; seviye içinde asla. Gösterildi bilgisi `LbState`'e yeni alan olarak yazılır (ör. `autoShown`; kayıtla birlikte yedeklenir, geri yüklemede tekrar çıkmaz). Oyuncu pencereyi görmeden ayrılırsa pencere gösterilmez. (c) **Ayrılan yeniden eklenmez:** `LbState`'e yeni alan `optedOut` (varsayılan false); `leave()` true yapar, elle katılınca (kart / "Evet, katıl") false olur. Otomatik katılım `optedOut=true` iken asla çalışmaz. "Farklı bir Play Games hesabı" penceresinde "Şimdi değil" (`declineChangedAccount`) da `optedOut=true` sayılır. **Bilinen sınır:** 1.4.0 kaydında `leave()` hem `joined` hem `acct`'yi siler; 1.4.0'da ayrılmış oyuncu hiç katılmamış oyuncudan AYIRT EDİLEMEZ. Bu yüzden 1.4.0'da ayrılmış (en fazla birkaç) oyuncu 1.4.1'de bir kez otomatik eklenir ve (b)'deki pencereyi görür; Ayarlar'dan yeniden ayrılabilir (CEO bilgisine sunuldu). Geçiş: eski kayıtta alan yoksa `optedOut=false`, `autoShown=false`; test zorunlu (1.4.0 kaydı → 1.4.1). (d) **Bölge:** UMP `getPrivacyOptionsRequirementStatus()` == `required` ise (AdMob'daki AEA/İngiltere/İsviçre onay mesajının çıktığı bölgeler) otomatik katılım YOK, eski kart kalır. Durum `notRequired` değilse (bilinmiyor/onay bilgisi henüz güncellenmemiş/hata) da otomatik katılım yok; bir sonraki açılışta yeniden bakılır. UMP ülke vermez; tahmin (dil, saat dilimi, SIM) kullanılmaz. Koddaki `_privacyRequired` bool'u yetmez (unknown da false): durum üç değerli okunur ve yalnız `== notRequired` iken otomatik katılım olur; açılıştaki onay bilgisi güncellemesi (`requestConsentInfoUpdate`) bitmeden karar verilmez. Bölgeler "en az AEA/İngiltere/İsviçre" (ABD eyalet mesajı açılırsa ABD'de de required gelebilir; yalnız otomatik katılımı kısar, zararsız). Doğruluk AdMob'daki GDPR mesajının yayında olmasına bağlı (DURUM: yayında, 25 Kasım); Sohbet 1.4.1 öncesi AdMob › Gizlilik ve mesajlaşma'da yeniden doğrular. (e) Play Games hesabı olmayanlarda profil penceresi yine kapalı (`SUPPRESS_GAME_PROFILE_CREATION`), kart kalır. (f) Ayarlar'da katılmış oyuncuya `lbSignedAs` altında `lbNameNote`. Metinler: docs/39. Aynı sürümde: gizlilik politikası 3.6, mağaza metnindeki "isteğe bağlıdır" cümlesi, veri güvenliği formu (Sohbet). | 13.12 |

## 2. Play Console'da açılacak tablolar (sahip yapar, Code adımları verir)

Play Games tablosu her oyuncunun gönderdiği **en yüksek tek değeri** tutar, toplamaz. Bu yüzden 3 tablo:

| Tablo | Gönderilen değer | Uygulamada gösterilen |
|---|---|---|
| Haftalık puan | Bu haftanın toplam puanı (yerelde biriktirilir, hafta başında sıfırlanır) | "Bu hafta" = tablonun **haftalık** zaman aralığı |
| Toplam puan | Tüm zamanların toplam puanı (yerelde biriktirilir) | "Tüm zamanlar" |
| En yüksek seviye | Bitirilen en yüksek seviye no | "En yüksek seviye" |

- Sıralama düzeni: büyük değer üstte. Hile koruması: Play'in "aralık dışı skorları gizle" ayarı açık (makul üst sınırlar Code önersin).
- Haftanın sınırı Play Games'in haftalık sıfırlamasıyla eşlenir (yerel saat değil): **Pazar 07:00 UTC** — Google belgesi ve denetim (docs/32) doğruladı.
- Hile koruması sınırları (Play Console'da **kuruldu, 7 Aralık 2026**; yayından sonra değiştirilemez; kurcalama koruması açık). Denetimin önerisi (60M / 1,5M / 99.999) sonsuz bölümler için dar bulunduğundan sahip onayıyla genişletildi: **Haftalık puan 1–5.000.000; Toplam puan 1–200.000.000; En yüksek seviye 1–999.999.** Kimlikler: docs/33 "Kurulum sonucu".
- İnternet yokken puanlar yerelde kuyrukta bekler, bağlantı gelince gönderilir (kayıt biçimi değişirse geçiş kodu + test — CLAUDE.md "Kullanıcı verisi").
- Mevcut oyuncuların geçmiş ilerlemesi: Toplam puan ve En yüksek seviye ilk girişte mevcut yıldızlardan hesaplanıp gönderilir (rahat mod yarılaması geçmişe uygulanamaz — kayıt rahat mod bilgisini tutmuyorsa tam puan sayılır; Code kaydı kontrol edip raporlasın).

## 3. Ekranlar (önizlemedeki gibi)

- **Ana menü:** Harita | Mağaza satırının altında Sıralama | Davet et.
- **Sıralama:** sekmeler Puan / En yüksek seviye; Puan'da Bu hafta / Tüm zamanlar; açıklama satırı; "Senin sıran" kartı (#sıra + değer, sıralamada değilse "İlk seviyeni bitir…"); ilk 20 liste (ilk 3 madalyalı; senin satırın vurgulu, 20 dışındaysa "⋯" ile sona); altta "Arkadaşını davet et" + "Puan nasıl hesaplanır?".
  - Liste verisi Play Games'ten (herkese açık görünüm). Önizlemedeki adlar örnek veridir.
- **Katılmamış oyuncu:** "Sıralamaya katıl" kartı + "Şimdi değil" + "Giriş isteğe bağlıdır…" notu. İki hâl (karar 10):
  - Play Games sessiz girişi **başarılıysa**: `lb.join_text_ready` + düğme `lb.join_btn_ready` ("Sıralamaya katıl"); basınca giriş penceresi yok, doğrudan katılır.
  - Sessiz giriş **yoksa**: `lb.join_text` + düğme `lb.join_btn` ("Google Play Games ile giriş yap") → Play Games giriş penceresi.
  - Oyun açılışında hiçbir pencere çıkmaz; katılmadan puan gönderilmez.
- **İnternet yok:** kart + yerel haftalık/toplam puan + "Yeniden dene".
- **Puan nasıl hesaplanır?** penceresi: 4 kademe tablosu + kural 6–8 maddeleri.
- **Seviye sonu:** jetonun yanında "+{n} puan" (yalnızca puan > 0 ise).
- **Ayarlar:** "Sıralama ve davet" bölümü: Play Games durumu + katılmamışsa "Sıralamaya katıl", katılmışsa **"Sıralamadan ayrıl"** (onay penceresi, karar 12) + `lb.manage_note`; "Arkadaşını davet et". "Çıkış yap" yok.
- **Davet penceresi:** mesaj önizlemesi + "WhatsApp ile gönder" (paket `com.whatsapp`, yoksa genel paylaşım) + "Başka uygulamayla paylaş" + "Kapat". Bağlantı: `https://play.google.com/store/apps/details?id=com.arrowtile.puzzle`.
- Metin anahtarları: `game/js/i18n.js` içindeki `lb.*`, `inv.*`, `settings.social` (tr/en/de/ar). `pv.*` yalnızca önizlemeye aittir, Flutter'a taşınmaz. 1.3.0 dilleri (es/pt/id/ru) çevirileri: `docs/31-fazb-ceviriler.json` (45 anahtar; Sohbet, 5 Aralık 2026). "Google Play Games" adı her dilde çevrilmeden kalır; ru'da sayılar "Очки: {n}" kalıbıyla (çoğul eki sorunu yok, oyundaki "Монеты: {n}" gibi).

## 4. Aynı sürümde zorunlu olanlar

- Uyumluluk + güvenlik denetimi (CLAUDE.md kural 19; yeni SDK: Play Games Services). Önce yalnızca rapor.
- Gizlilik politikası 3.6 (liderlik) ve 3.7 (davet) bölümleri gerçek davranışa göre (Sohbet, 8 dil) + Play veri güvenliği formu: "Kişisel bilgiler: Ad / Kullanıcı kimlikleri" + "Uygulama etkinliği" (puanlar), paylaşılıyor (karar 14) — sahip.
- Yeni Android izni beklenmiyor (Play Games ve paylaşım ek izin istemez); çıkarsa önceden bildirilir.
- Reklam kuralları değişmez. Banner: menü, harita ve (CEO kararı 7 Aralık 2026) Sıralama ekranı; ayrıntı docs/35 ve DURUM.

## 5. Metin değişiklikleri (6 Aralık 2026, kararlar 10–14)

Yeni anahtarlar 8 dilde: `docs/31-fazb-karar-metinleri.json` (15 anahtar). Code bunları ARB'lere taşır; eski anahtarlardan **`lb.week_note`, `lb.sign_out`, `lb.signed_in_toast` kaldırılır** (`docs/31-fazb-ceviriler.json` ve `game/js/i18n.js`'teki karşılıkları Flutter'a taşınmaz). Ayarlar'daki durum satırı: katılmışsa `lb.signed_as` ({name}), katılmamışsa `lb.signed_out`.

| Anahtar | Türkçe | Nerede |
|---|---|---|
| `lb.week_reset` / `lb.week_reset_soon` / `lb.week_reset_min` | Yeni haftaya {d} g {h} sa / {h} sa {m} dk / {m} dk | Bu hafta görünümünün açıklama satırı |
| `lb.join_btn_ready`, `lb.join_text_ready` | Sıralamaya katıl / Google Play Games hesabın hazır… | Katılma kartı (sessiz giriş başarılı) |
| `lb.joined_toast` | Sıralamaya katıldın | Katılınca kısa bildirim |
| `lb.leave`, `lb.leave_title`, `lb.leave_text`, `lb.leave_confirm`, `lb.left_toast` | Sıralamadan ayrıl… | Ayarlar + onay penceresi (vazgeç: `common.cancel`) |
| `lb.manage_note` | Play Games hesabını telefonunun Google ayarlarından yönetebilirsin. | Ayarlar, ayrıl düğmesinin altı |
| `lb.account_changed_title/_text/_yes` | Farklı bir Play Games hesabı… ({name}) | Başka hesap algılanınca (hayır: `lb.join_later`) |

- Geri sayımda kısaltmalar bilinçli (Rusça/Arapça çoğul eki sorununu önler). Rakamlar her dilde Batı rakamı, oyundaki diğer sayılarla aynı.
- Web önizlemesi (`game/`) bu değişikliklerle güncellenmedi; Flutter için kaynak bu bölüm + JSON dosyasıdır.

## 1.5.2 puan düzeltmeleri (CEO "başla", 2 Ocak 2027)

- **Saat değişimi:** telefonun saati başka haftaya alınıp düzeltilirse haftalık puan geri gelir; arada kazanılan eklenir. Ayırt etme: açılış sayısı + (duvar saati − açılıştan beri geçen süre), MainActivity `pg` kanalı `boot`; izin yok, cihazdan çıkmaz. Olağan hafta geçişinden sonra saati geri almak geçen haftanın puanını getirmez. Sınır: saat oynanmışken telefon yeniden başlatılırsa geri gelmez.
- **Yedek kodu:** kod toplam puanı da taşır (`lbp`, eski sürümler yok sayar). Koddaki değer yıldızların tam puanını aşamaz, yarısının altına inemez. Eski kodda yıldızlar aynıysa toplam değişmez, farklıysa eskisi gibi tam puan.
