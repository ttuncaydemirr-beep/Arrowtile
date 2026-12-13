# Arrowtile — Çapraz tanıtım yerleri raporu

**Hazırlayan:** Sohbet (Claude GM) · **Tarih:** 13 Aralık 2026 · **Durum:** CEO kararları verildi (13 Aralık 04:23): A ve B şimdi yapılsın; uygulama içi tanıtımda **Zarfla P1** (ChatGPT önerisi kabul), LiD Koçu P2; mağaza denemeleri ertelendi (docs/38).
**Girdiler:** GM-017 madde 3, GM-018 §4 (ChatGPT önceliği: Zarfla P1, LiD Koçu P2; Miyo ve Tidy Nook kapsam dışı), Arrowtile kodu (main, 1.4.0).

## 1. Bugünkü durum

Öncelik: P1 = birinci, P2 = ikinci öncelik.

| Uygulama | Play durumu (13 Aralık) | Kitle | Arrowtile'a uyum |
|---|---|---|---|
| Arrowtile | Üretimde (1.4.0, 8 dil) | 13+, bulmaca oyuncusu | — |
| Zarfla | Kapalı test (üretim başvurusu reddedildi, ek 14 gün test sürüyor) | Yetişkin, Türkiye, düğün/etkinlik hazırlayan | Orta: geniş yetişkin kitle ama kısa süreli kullanım (etkinlik bitince uygulama bırakılır) |
| LiD Koçu | Kapalı test (aynı durum; üretim başvurusuna kadar yeni sürüm yok, 1.1.9 uyum düzeltmesi hariç) | Yetişkin, Almanya'da vatandaşlık sınavına hazırlanan (Türkçe/Almanca konuşan çok) | İyi: Arrowtile'da tr ve de var; kullanıcı haftalarca hergün uygulamayı açıyor |
| Miyo, Tidy Nook | — | Çocuk | **Kapsam dışı** (Aileler politikası, CEO/GM kararı) |

**Sonuç:** Bugün çapraz tanıtım yapılabilecek ikinci bir üretim uygulaması yok. Uygulama içi yerler **plan** olarak hazırlanır; Zarfla ve LiD Koçu üretime çıktıkça devreye girer. Kod gerektirmeyen iki yer ise hemen kullanılabilir (bölüm 2).

## 2. Hemen yapılabilecek, kod gerektirmeyen yerler

| # | Yer | Ne yapılır | Kim | Maliyet |
|---|---|---|---|---|
| A | **Play geliştirici profili** (Play Console › Geliştirici hesabı › Geliştirici profili; en az bir yayında uygulama şartı Arrowtile ile sağlanıyor) | Demir Games Studio sayfası: simge 512x512, başlık görseli 4096x2304, kısa tanıtım metni, web sitesi, **öne çıkan uygulama = Arrowtile**. Paylaşılabilir bir adresi olur; mağazada "Demir Games Studio"ya dokunan herkes bunu görür. (Kaynak: support.google.com/googleplay/android-developer/answer/9873827) | Görseller ve metin Sohbet; Play Console'a giriş CEO | Küçük iş, 0 TL |
| B | **Stüdyo sitesi** (https://ttuncaydemirr-beep.github.io/) | Ana sayfada Arrowtile kartını en üste al, Play bağlantısına kaynak etiketi ekle (bkz. bölüm 4). | Stüdyo sitesi sohbeti | Küçük iş, 0 TL |

Not: Zarfla'nın davetli sayfası (her davetiye birçok misafire açılır) en çok görülen yüzeyimiz olacak; ama orası düğün/nişan sayfası. Oraya oyun tanıtımı koymak yerine yalnızca küçük bir "Bu davetiye Zarfla ile hazırlandı" bağlantısı önerilir (Zarfla'nın kendi büyümesi için). **Arrowtile tanıtımı davetli sayfasına konmaz.**

## 3. Uygulama içi yerler (plan; üretime çıkıştan sonra)

Ortak kurallar (GM-018 §4 ile aynı): zorunlu açılır pencere yok, bildirim yok, reklam SDK'sı yok, uygulamalar arasında kullanıcı verisi paylaşımı yok. Yalnızca kullanıcının kendisinin dokunduğu bir satır/kart; bağlantı Play mağaza sayfasını açar.

| # | Nereden → nereye | Yer | Öncelik | Ne zaman |
|---|---|---|---|---|
| C | Arrowtile → stüdyonun diğer uygulamaları | **Ayarlar** ekranında "Destek / Gizlilik / Lisanslar" grubunun yanına tek satır: "Diğer uygulamalarımız" → Play geliştirici sayfası. (Ayarlar'da destek e-postası (mailto), uygulama içi Gizlilik ekranı ve Lisanslar var; `url_launcher` zaten kullanılıyor, yeni paket/izin gerekmez.) | P2 | 27 Ocak'tan sonra (yeni özellik yasağı) ya da CEO onaylarsa Ocak bakım sürümüyle (4 Dependabot güncellemesinden ayrı dalda ve ayrı testle). Play'de en az bir uygulama daha yayında olmadan anlamsız. |
| D | LiD Koçu → Arrowtile | Yalnızca Ayarlar veya "Hakkında"da "Demir Games Studio'nun bulmaca oyunu: Arrowtile" kartı. Sınav sonucu ekranında, sınav akışında veya reklamların yakınında hiçbir öneri gösterilmez. | **P1** | LiD Koçu üretim onayından sonraki ilk sürüm (1.2) |
| E | Zarfla → Arrowtile | Ayarlar / Hakkında'da "Diğer uygulamalarımız" satırı. Davetiye oluşturma akışında ve davetli sayfasında **yok**. | P2 | Zarfla üretim onayından sonra |
| F | Arrowtile → LiD Koçu | Gerek yok: Arrowtile oyuncusunun vatandaşlık sınavı ihtiyacı çok dar. C satırı yeterli. | — | — |

**ChatGPT önceliğinden ayrıldığım nokta:** GM-018 Zarfla'yı P1 yapmış. Ben Arrowtile'a oyuncu getirmek için **LiD Koçu'yu P1** öneriyorum: kullanıcısı her gün ve haftalarca uygulamayı açıyor, Almanca/Türkçe konuşuyor (Arrowtile'da ikisi de var). Zarfla kullanıcısı etkinlik bitince uygulamayı bırakıyor ve Ayarlar'a nadiren giriyor. Karar CEO'nun; iki GM'nin ortak son kontrolünde (17 Aralık) konuşulacak.

## 4. Ölçüm

- Her bağlantıya Play kaynak etiketi (UTM = hangi bağlantıdan gelindiğini gösteren ek; kişisel veri taşımaz): `https://play.google.com/store/apps/details?id=com.arrowtile.puzzle&referrer=utm_source=<kaynak>%26utm_medium=<yer>` (ör. `utm_source=lidkocu&utm_medium=ayarlar`, `utm_source=studyo-sitesi&utm_medium=anasayfa`).
- Play Console › Kullanıcı edinme raporlarında UTM ile izlenen kaynaklar ayrı görünür (Play'in bu raporu eşik altı sayıları gizleyebilir; bizim sayılarla uzun süre "veri yok" görülebilir — doğrulanmadı, ilk yayından sonra kontrol edilecek).
- Haftalık rapora "çapraz tanıtım edinimi" satırı eklenir; veri yoksa BİLİNMİYOR.

## 5. Politika ve risk kontrolü

- Aynı geliştiricinin kendi uygulamalarına bağlantı vermesi reklam sayılmaz; reklam SDK'sı eklenmez → Play veri güvenliği formu ve gizlilik politikası **değişmez** (yeni veri toplanmıyor). UTM etiketi kişisel veri taşımaz.
- Bağlantılardan önce Play Console'da Arrowtile'ın hedef kitle ayarında 13 yaş altının seçili olmadığı bir kez kontrol edilir (bugünkü kayıt: 13+).
- A satırındaki geliştirici profili şartları ve görsel ölçüleri CEO Play Console'da girerken ekranda teyit edilir.
- Çocuk uygulamalarından (Miyo, Tidy Nook) Arrowtile'a ya da tersi yönde bağlantı **yok**.
- Arrowtile'daki C satırı yeni bir özellik sayılır → 27 Ocak kuralı geçerli; erken yapılacaksa CEO onayı gerekir.
- Kodla ilgili kısımlar (C, D, E) Code'un işidir; bu rapor yalnız yer ve kural önerir.

## 6. CEO'dan istenen kararlar

1. A (Play geliştirici sayfası) ve B (stüdyo sitesi düzenlemesi) şimdi yapılsın mı? (Küçük iş, 0 TL, 18 Aralık mağaza güncellemesiyle birlikte olabilir.)
2. Uygulama içi önceliği: LiD Koçu P1 mi (Claude önerisi), Zarfla P1 mi (ChatGPT önerisi)?
3. Arrowtile Ayarlar satırı (C): 27 Ocak'tan sonra mı, Ocak bakım sürümüyle mi?
