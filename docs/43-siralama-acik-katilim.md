# Karar 17 — Sıralamaya açık katılım (otomatik katılımın yerine, 1.4.1)

CEO kararı: 19 Aralık 2026 (GM Yardımcısının KVKK görüşü GM-333 üzerine; CEO bu sohbette teyit etti).
**docs/31 karar 15'in (otomatik katılım, tek seferlik bildirim, bölge ayrımı) yerine geçer.** Karar 16 (Herkes/Arkadaşlar, sıralama adı) aynen geçerli.
Metinler (8 dil, 4 anahtar): `docs/43-siralama-acik-katilim-metinleri.json`. Gizlilik metinleri: docs/41 (bu kararla güncellendi).

## 17a. Ne değişiyor

- **Kimse kendiliğinden sıralamaya eklenmez**, hiçbir ülkede. UMP/bölge ayrımı kalkar: herkese aynı soru.
- Sessiz Google oturumu (Google'ın kendi davranışı) katılım sayılmaz. Oyuncu "Katıl" demeden: sıralama için oyuncu adı/kimliği okunmaz, puan gönderilmez (yerel puan hesabı sürer, gönderim kuyruğu oluşmaz), arkadaş listesine dokunulmaz.
- Kaldırılır: otomatik katılım yolu (`tryAutoJoin` vb.), tek seferlik "Sıralamadasın!" penceresi, `lbAutoTitle`/`lbAutoText` metinleri (docs/39; check-arb'deki docs/39 karşılaştırması da), `autoShown`/`autoPending` mantığı. `lbNameNote` kalır.

## 17b. Soru penceresi

- Ne zaman: oyuncu **en az bir seviye bitirdikten sonra ana menüye ilk dönüşünde**, bir kez. Seviye içinde, reklam veya başka pencereyle aynı anda, ilk açılış hikâyesinde asla. Oyunu engellemez.
- İçerik: `lbAskTitle`, `lbAskText`, iki **eşit** düğme `lbAskYes` / `lbAskNo` (aynı boyut, aynı yazı ağırlığı, biri ötekinden belirgin değil), altında gizlilik politikası bağlantısı (`privacyTitle`, oyun içi gizlilik ekranını açar).
- **Katıl:** yerel puanlar (haftalık, toplam, en yüksek seviye) katılımda gönderilir (metin bunu söylüyor). Play Games hesabı hazırsa doğrudan katılır (mevcut elle katılım yolu, `optedOut=false`); değilse mevcut "Google Play Games ile giriş yap" akışı. Giriş başarısız veya giriş ekranında iptal → katılım yok, başarısızlıkta mevcut `lbJoinFailed`; soru yeniden sorulmaz (Ayarlar'dan katılabilir).
- **Hayır, teşekkürler:** `optedOut=true` (+ `outAt`, `outVer`), bir daha sorulmaz.
- Soru **yalnız bir kez** gösterilir: `asked=true` pencere ekranda göründüğü anda kaydedilir. Pencereyi geri tuşu/dışarı dokunma ile kapatmak, pencere açıkken uygulamanın kapanması, çevrimdışı olmak **onay sayılmaz**: hiçbir şey gönderilmez, soru bir daha sorulmaz, `optedOut` değişmez (Ayarlar'dan ve Sıralama kartından katılım hep açık).
- Görünürlük: Herkes tablosunda kimlerin göründüğü oyuncunun Play Games profil ayarlarına bağlıdır (Google); metin bunu parantezle söylüyor.
- Ayarlar'daki "Sıralamaya katıl" ve Sıralama ekranındaki mevcut katılma kartı her zaman açık kalır.

## 17c. Eski kayıtlar (1.4.0) ve hesaplar

- 1.4.0'da açıkça katılmış (`joined=true`, aynı hesap özeti) oyuncu: katılımı korunur, soru sorulmaz (kapsam aynı: aynı tablolar; arkadaş tablosu ayrıca Google izni ister).
- 1.4.0 kaydında `out` alanı yoktur (1.4.1 hiç yayınlanmadı), yani bilinen ret kaydı yok. 1.4.0'da `joined=false` olan herkes (hiç katılmamış veya ayrılmış — ayırt edilemiyor): **kendiliğinden eklenmez**, 17b'deki soru bir kez sorulur.
- Farklı Play Games hesabı: mevcut "Farklı bir Play Games hesabı" penceresi (karar 13) aynen; doğrulamadan gönderim yok.
- Yedekten geri dönüşte: kayıttaki `joined=true` yalnız hesap özeti eşleşirse geçerli (mevcut kural).
- Ayrılınca: yeni ve bekleyen gönderimler kesilir; daha önce gönderilenler Google'da kalır (mevcut `lbLeaveText` bunu söylüyor).
- Tercih kaydı: kayıt dosyasında yalnız `out` (hayır/ayrıldı) + `outAt`/`outVer`, `asked` (soru gösterildi mi) ve katılım zamanı/sürümü (`joinedAt`, `joinedVer`: sürüm adı ve gün). Önceki 1.4.1 dalındaki `autoShown`/`autoPend` alanları okunursa yok sayılır. Başka kişisel veri yok. 1.4.0 kaydından geçiş testi zorunlu.

## 17d. Arkadaşlar (karar 16 ile)

- Arkadaşlar grubu yalnız katılmış oyuncuda ve oyuncu sekmeyi seçip "Arkadaşlarımı göster"e basınca (16b). Tam arkadaş listesi çekilmez; yalnız Google'ın sosyal tablosu (`friendsOnly`) yüklenir. İzin reddi/iptali Herkes'i ve oyunu etkilemez. Arkadaş verisi (adlar, kimlikler, puanlar) kalıcı kaydedilmez, önbelleğe alınmaz, Analytics/Crashlytics/loglara yazılmaz (karar 16c).

## 17e. Testler (Code)

İlk ana menü dönüşü (seviye bitmeden soru yok); kabul (hesap hazır / giriş gerekli / giriş başarısız); ret; kapatma (ve pencere açıkken uygulamanın kapanması) → bir daha sorulmaz; çevrimdışıyken kabul ve yeniden bağlanınca gönderim; hesap değişimi; 1.4.0 kayıtları (`joined=true` aynı hesap, `joined=false`, farklı hesap); ayrılma sonrası bekleyen gönderimin kesilmesi; **seçimden önce sıfır sıralama/kimlik/arkadaş çağrısı** (sahte servisle sayaç testi); arkadaş izni reddi ve Google ayarlarından iznin geri alınması → Herkes ve oyun etkilenmez; arkadaş verisinin hiçbir kayda/önbelleğe/loga yazılmadığı; taşma 8 dil × 320x568 / 360x640 × yazı 1.3× (ar RTL), iki düğmenin eşit genişliği.
Telefonda denenmeli: gerçek Play Games hesabıyla kabul ve ret, sessiz giriş açıkken sorudan önce hiçbir gönderim olmadığı (Play Games tablosunda puan görünmemeli).

## 17f. Aynı sürümde

- GM-333'ten bilinçli fark: soru "ilk uygun ana menü" yerine **en az bir seviye bittikten sonraki ilk ana menü dönüşünde** (oyuncu oyunu tanısın; CEO kararı, GM Yardımcısına bildirildi).
- Geçmiş puanların aktarımı pencere metninde (`lbAskText`) açıklanıyor; gizlilik metinlerinde ayrıca yazılmadı. (Sohbet / CEO / GM Yardımcısı)

- Gizlilik: docs/41 bu kararla yeniden yazıldı (oyun içi `privacyPGames`, site 3.6, hukuki tablo satırı; TR satırında "sözleşmenin ifası" kaldırıldı, yalnız açık rıza). Site dalı `sohbet/arrowtile-gizlilik-1-4-1` buna göre güncellenir.
- Mağaza dalı `sohbet/magaza-siralama-1-4-1` ("isteğe bağlıdır; istediğin zaman Ayarlar'dan ayrılabilirsin") açık katılımla da doğru → değişmez.
- Veri güvenliği formu: "Kullanıcılar seçebilir" yanıtı açık katılımla daha da doğru; arkadaş tablosu için fark kontrolü (docs/40 §2) CEO'da.
- **Açık hukuki konular (GM Yardımcısı, gönderimden önce):** (1) KVKK md. 9 yurt dışı aktarım mekanizması — Google'a düzenli aktarım için hangi dayanak (açık rıza düzenli aktarımda yeterli değil; standart sözleşme / Google koşulları?) — somut öneri ve gerekirse avukat görüşü. Oyun içi ve sitede şimdilik yalnız şeffaflık cümlesi var ("Türkiye dışındaki sunucularda saklanabilir"); dayanak beyanı eklenmedi. (2) Reşit olmayanlar: hedef kitle 13+, Play Games gözetimli hesap kurallarını Google uygular; ek yaş kontrolü gerekip gerekmediği.
