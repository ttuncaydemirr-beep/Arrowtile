# 1.4.1 — Sıralamaya otomatik katılım: yayın öncesi Sohbet işleri

> **19 Aralık 2026 — karar 17 (docs/43) ile güncellendi:** otomatik katılım kaldırıldı, herkese açık soru. §1 mağaza cümlesi aynen geçerli (açık katılımla da doğru). §2 veri güvenliği: "kullanıcılar seçebilir" yanıtı geçerli; arkadaş tablosu için fark kontrolü eklenir. §3 AdMob AB mesajı artık katılım için kapı değil (bölge ayrımı yok), yalnız reklam onayı için geçerli. Gizlilik metinleri: docs/41 (karar 17 sürümü).

Kaynak: docs/31 karar 15 (CEO onayı 13 Aralık 2026). Kod `claude/siralama-otomatik` ile main'de (1969b83).
Bu belgedeki değişiklikler **1.4.1 incelemeye gönderilmeden hemen önce** uygulanır; 18 Aralık mağaza yüklemesine (docs/07) dokunulmaz.

## 1. Mağaza metni — tek cümle değişir (8 dil)

docs/07'deki uzun açıklamada "isteğe bağlıdır" cümlesi şu hâle gelir. Cümle hem AB/AEA/İngiltere'de kartla katılan hem de
otomatik eklenen oyuncu için doğrudur (Google tanımı: oyuncu dışarıda kalmayı/ayrılmayı seçebiliyorsa "isteğe bağlı").
"İstersen ... katıl" cümlesi (ASO metni) değişmez. Her dilde ~40–60 karakter eklenir; 4000 sınırının çok altında kalır.

| Dil | Eski | Yeni |
|---|---|---|
| tr | Sıralamaya katılım isteğe bağlıdır. | Sıralamaya katılım isteğe bağlıdır; istediğin zaman Ayarlar’dan ayrılabilirsin. |
| en | Ranking participation is optional. | Ranking participation is optional; you can leave anytime in Settings. |
| de | Die Teilnahme an der Rangliste ist freiwillig. | Die Teilnahme an der Rangliste ist freiwillig; du kannst sie jederzeit in den Einstellungen verlassen. |
| ar | المشاركة في الترتيب اختيارية. | المشاركة في الترتيب اختيارية، ويمكنك المغادرة في أي وقت من الإعدادات. |
| es | La participación en la clasificación es opcional. | La participación en la clasificación es opcional; puedes salir en cualquier momento desde Ajustes. |
| pt | A participação no ranking é opcional. | A participação no ranking é opcional; você pode sair a qualquer momento nos Ajustes. |
| ru | Участие в рейтинге необязательно. | Участие в рейтинге необязательно: выйти можно в любой момент в настройках. |
| id | Keikutsertaan dalam peringkat bersifat opsional. | Keikutsertaan dalam peringkat bersifat opsional; kamu bisa keluar kapan saja di Pengaturan. |

Uygulama: docs/07'de yalnız bu cümle değiştirilir, sonra `node tools/validate-i18n.js`; mağazaya yükleme Code iş akışıyla, CEO onayıyla.

## 2. Play veri güvenliği formu — beklenen sonuç: DEĞİŞİKLİK YOK

Google'ın tanımına göre (Play Console Yardım, "Data safety", 13 Aralık 2026'da okundu): oyuncu toplamayı seçebiliyorsa
(katılma **veya ayrılma**) ve bu her bölgedeki her kullanıcı için geçerliyse veri "isteğe bağlı" işaretlenebilir. 1.4.1'de
AEA/İngiltere/İsviçre'de oyuncu katılmayı seçer, diğer bölgelerde ayrılmayı seçebilir → karar 14'teki yanıtlar geçerli kalır.

CEO'nun Play Console'da yapacağı kontrol (1.4.1 incelemeye gönderilmeden önce, 2 dakika):
1. Play Console › Arrowtile › Politika › Uygulama içeriği › Veri güvenliği › Yönet.
2. Şu üç veri türünün yanıtları karar 14'teki gibi olmalı: **Ad** (oyuncu adı), **Kullanıcı kimlikleri** (oyuncu kimliği),
   **Uygulama etkinliği** (puanlar) — toplanıyor, **paylaşılıyor**, "Kullanıcılar bu verinin toplanıp toplanmayacağını seçebilir",
   amaç: uygulama işlevselliği.
3. Hepsi böyleyse **hiçbir şey kaydetme**, çık. Farklıysa Sohbet'e ekran görüntüsü gönder.

## 3. AdMob AB gizlilik mesajı — yayında mı? (otomatik katılımın doğruluğu buna bağlı)

AB/AEA/İngiltere/İsviçre istisnası, Google'ın onay aracının o bölgelerde "gizlilik seçenekleri gerekli" demesine dayanır.
Bu ancak AdMob'daki GDPR mesajı **yayındaysa** olur. Mesaj yayında değilse AB'deki oyuncu da otomatik eklenir.

CEO kontrolü (1.4.1 incelemeye gönderilmeden önce):
1. https://apps.admob.com/v2/privacymessaging adresini aç (AdMob › Gizlilik ve mesajlaşma).
2. "Avrupa düzenlemeleri" (GDPR) kartında Arrowtile mesajının durumu **Yayınlandı** olmalı.
3. Ekran görüntüsünü Sohbet'e gönder. "Taslak" veya "Yayınlanmadı" ise 1.4.1 gönderilmez, önce mesaj yayınlanır.

## 4. Gizlilik politikası 3.6 — stüdyo sitesi

Arrowtile gizlilik sayfası (https://ttuncaydemirr-beep.github.io/privacy/arrowtile/) 3.6 bölümü ve "hukuki dayanak" tablosundaki
sıralama satırı otomatik katılımı anlatacak şekilde güncellenir (8 dil; metinler docs/41). Stüdyo sitesinde ayrı dalda
(`sohbet/arrowtile-gizlilik-1-4-1`) hazırlanır, **1.4.1 incelemeye gönderilmeden hemen önce** yayınlanır (CEO "birleştir");
"Son güncelleme" tarihi yayın günü yazılır.

**Bilinen sınır (metne yansıtılmadı, bilinçli):** "Ayrıldıktan sonra kendiliğinden yeniden eklenmezsiniz" cümlesi, 1.4.0'da ayrılmış
birkaç oyuncu için ilk 1.4.1 açılışında geçerli değildir (1.4.0 kaydı ayrılanı ayırt edemiyor; docs/31 karar 15c). Bu oyuncular
bildirimi görür ve yeniden ayrılabilir; 1.4.1'den sonra ayrılan hiçbir zaman yeniden eklenmez. CEO bilgisinde.

**Oyun içi gizlilik ekranı da değişmeli (Code, 1.4.1 ile):** ARB `privacyPGames` içindeki aynı cümle 8 dilde docs/41
`app_privacyPGames`'teki "yeni" metinle değişir; oyun içi "Son güncelleme" tarihi (`privacyUpdated {v}`) 1.4.1 tarihine çekilir
(1.4.0'dan kalan tarih düzeltmesi de böylece kapanır). Code görev metni Sohbet'ten verilir.

## 5. Web önizlemesi

`game/js/i18n.js`'e 3 metin eklendi (tr/en/de/ar; web 4 dil taşır): `lb.auto_title`, `lb.auto_text`, `lb.name_note` —
docs/39 ile birebir. Web önizlemesine pencerenin kendisi eklenmedi (Flutter'da hazır; web önizlemesi Faz B karar 10–14'te de
güncellenmemişti, docs/31 §5).

## 6. Telefonda denenecekler (1.4.1 kapalı testi)

- Türkiye'de, Play Games hesabı açık telefonda: ilk açılışta giriş penceresi açılmadan "Sıralamadasın!" penceresi bir kez çıkar.
- Pencere: Tamam kapanır; Ayarlar, Ayarlar'ı açar; ikinci açılışta pencere çıkmaz.
- Ayarlar › Sıralama: adın altında "Sıralamada Google Play Games adın görünür…" notu.
- "Sıralamadan ayrıl" → uygulamayı kapat-aç → yeniden eklenmez.
- Sıralama ekranında kendi adın ve puanın görünür.
