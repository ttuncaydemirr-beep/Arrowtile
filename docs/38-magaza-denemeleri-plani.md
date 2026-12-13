# Arrowtile — Play mağaza girişi denemeleri planı

**Hazırlayan:** Sohbet (Claude GM) · **Tarih:** 13 Aralık 2026 · **Durum:** CEO onayına sunuldu (madde 2)
**Girdiler:** GM-018 §3 (deneme sırası ve hipotezler, ChatGPT), Play Yardım "Mağaza girişi denemeleri" (support.google.com/googleplay/android-developer/answer/12053285, 3 Aralık 2026 kopyası), ASO başlangıç ölçümü (00-DURUM, 13 Aralık).

## 1. Özet karar önerisi

**Aylık ~70 mağaza ziyaretçisiyle bir mağaza denemesi anlamlı sonuç veremez.** Hesap aşağıda. Bu yüzden öneri:
1. 18 Aralık güncellemesi **deneme olmadan, doğrudan herkese** yayınlanır (zaten öyle planlandı); etkisi önce/sonra karşılaştırmasıyla (7/14/28 gün) ölçülür.
2. Deneme **planı hazır tutulur ama açılmaz**; aylık mağaza ziyaretçisi **≥ 800** olunca (haftalık rapordan izlenir) 1. deneme açılır.
3. GM-018'deki deneme sırası aynen korunur.

## 2. Neden şimdi değil (hesap)

Varsayım: bugünkü dönüşüm ~%30 (varsayılan giriş %30,4). Dönüşüm %30'dan %36'ya çıkarsa bunu fark edebilmek istiyoruz; %90 emin, %80 yakalama şansıyla bakıyoruz (standart iki oran testi; Play'in kendi hesabı değil, tahmin).

| Kurulum | Gereken toplam ziyaretçi | ~70 ziyaretçi/ay ile süre |
|---|---|---|
| 1 varyant, kitle %100 (yarı yarıya bölünür) | ~1.520 | ~94 hafta (~1,8 yıl) |
| 1 varyant, kitle %50 | ~3.040 | ~188 hafta (~3,6 yıl) |
| 2 varyant, kitle %100 | ~2.280 | ~141 hafta (~2,7 yıl) |
| 2 varyant, kitle %50 | ~4.550 | ~283 hafta (~5,4 yıl) |

Play denemeleri **6 ayda kendiliğinden durur**. Yani bugünkü trafikle sonuç büyük olasılıkla "daha fazla veri gerekli" ya da "berabere" kalır. GM-018'deki gibi erken bitirip kazanan ilan etmek de yanlış olur (her iki GM bu görüşte).

**Ne zaman anlamlı olur:** 1 varyant / %100 kitle ile ~8 haftada bitmesi için ayda ~800 ziyaretçi gerekir. Bu eşik haftalık rapordaki "Mağaza girişleri › ziyaretçi" satırından izlenir. Deneme yalnız tr + en'de açılacağı için eşik **bu iki dilin ziyaretçisi** için ayrıca izlenir (toplamdan az olur).

## 3. Play kuralları (doğrulananlar)

- Aynı anda **1 varsayılan grafik denemesi** ya da **en fazla 5 yerelleştirilmiş deneme**.
- Varsayılan grafik denemesi: simge, özellik grafiği, ekran görüntüleri (varsayılan dilde; kendi yerel grafiği olan dillerin kullanıcıları dışarıda kalır). Yerelleştirilmiş deneme: bunlara ek olarak açıklamalar.
- Mevcut girişe karşı **en fazla 2 varyant**; kitle yüzdesi varyantlar arasında eşit bölünür.
- Hedef metrik: benzersiz kullanıcı yükleme tıklaması (ya da açma / ön kayıt). Denemenin yakalayabileceği en küçük fark (MDE) seçilir; daha küçük fark "berabere" sayılır.
- Kazanan uygulanınca değişiklik normal inceleme adımından geçer (bizde **yönetilen yayınlama açık** → CEO "Yayınla" demeden yayına girmez).
- Deneme 6 ay sonra otomatik durur.
- **Doğrulanamayanlar** (deneme oluşturma ekranında CEO ile birlikte bakılacak): "1 varsayılan grafik ya da 5 yerelleştirilmiş" sınırının ve 6 ay otomatik durmanın ekrandaki hali, güven düzeyi seçenekleri, "elde tutulan ilk kez yükleyenler" metriğinin hâlâ olup olmadığı, deneme sürerken mağaza girişi değişirse denemenin durup durmadığı, varyantların ayrıca politika incelemesine girip girmediği.

## 4. Deneme sırası (GM-018 §3, korunur)

| Sıra | Deneme | Tür | Hipotez | Not |
|---|---|---|---|---|
| 1 | İlk ekran görüntüsü | Yerelleştirilmiş, tr + en (en çok ziyaretçi alan iki dil) | Oyun mekaniğini doğrudan gösteren ilk kare dönüşümü artırır | Varyant: "ok tahtadan çıkıyor" anını gösteren kare |
| 2 | Kısa açıklama | Yerelleştirilmiş, tr + en | "İnternetsiz + süre baskısı yok" vurgusu edinimi artırır | 18 Aralık metni kontrol olur |
| 3 | İkinci ekran görüntüsü | Yerelleştirilmiş | "5.000 seviye" vurgusu değer algısını artırır | |
| 4 | Simge | Varsayılan grafik | Alternatif simge ilgiyi artırır | **Yalnız plan.** Simge değişikliği ayrıca CEO onayı ister (mevcut "maskot ok" 30 Kasım'da seçildi). |

Kurallar: aynı anda tek deneme; tek seferde tek öğe; en az 7 gün ve Play "sonuç hazır" demeden kazanan ilan edilmez; deneme sırasında mağaza girişinin başka yerine dokunulmaz.

## 5. Eşik gelene kadar yapılacak ölçüm (deneme yerine)

- 18 Aralık güncellemesinin gerçek yayın tarihinden **7, 14 ve 28 gün sonra** aynı iki ekran: "Kullanıcı sayısını artırın" (gösterim, edinim, dönüşüm) ve "Mağaza girişleri" (ziyaretçi, yükleme tıklaması, dönüşüm). Başlangıç değerleri 13 Aralık'ta kaydedildi (00-DURUM).
- Önce/sonra karşılaştırması kanıt değildir (mevsim, Play'in öne çıkarması karışır); raporda bu yazılır.

## 6. Roller

- Planın teknik tarafı, ayarlar, görseller: Sohbet (Claude GM). Varyant görselleri gerekirse Code iş akışıyla üretilir.
- Hipotez ve ticari yorum: ChatGPT GM.
- Denemeyi Play Console'da açmak ve kazananı uygulamak: CEO.

## 7. CEO'dan istenen karar

Denemeler aylık ~800 ziyaretçi eşiğine kadar ertelensin mi (öneri), yoksa sonuç alınamayacağını bilerek 18 Aralık'tan ~1 hafta sonra 1. deneme yine de açılsın mı?
