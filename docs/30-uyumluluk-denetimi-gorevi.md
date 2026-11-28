# Standart görev: Android uygulaması ve Google Play uyumluluk denetimi

Bu metin Tuncay'ın belirlediği standart denetim görevidir (28 Kasım 2026). Ne zaman yapılacağı ve
uyulacak kurallar CLAUDE.md "Denetimler" bölümündedir. Denetimi Claude Code yapar; görev metni her
denetimde aynen kullanılır. Değiştirmek için Tuncay'ın onayı gerekir.

---

GÖREV: ANDROID UYGULAMASI VE GOOGLE PLAY STORE UYUMLULUK DENETİMİ

GitHub üzerinden bağlı olduğun Android oyun projemin tamamını incelemeni istiyorum.

Oyunum Google Play Store'da yayımlanmıştır. Amacım uygulamanın Android cihazlarda güvenli, kararlı, hızlı ve Google Play Store'un güncel gereksinimlerine uygun çalışmasını sağlamaktır.

1. ANDROID UYUMLULUK KONTROLLERİ

Android sürümleriyle uyumluluğu kontrol et.
Güncel targetSdkVersion, minSdkVersion ve compileSdkVersion değerlerini incele.
Google Play'in güncel hedef API seviyesi gereksinimlerini resmi kaynaklardan doğrula.
Farklı ekran boyutları ve çözünürlüklerde oluşabilecek sorunları kontrol et.
Ekran yönü değişikliklerini ve uygulamanın arka plana alınmasını değerlendir.
Android yaşam döngüsü yönetimini kontrol et.
Gereksiz Android izinlerini tespit et.
Uygulamanın açılış ve kapanış davranışlarını incele.
Oyun ilerlemesinin güvenli şekilde kaydedildiğini doğrula.

2. GOOGLE PLAY STORE UYUMLULUĞU

Google Play'in güncel resmi geliştirici politikalarını incele.

Özellikle:

Hedef Android API seviyesi.
Android App Bundle (AAB) gereksinimleri.
64-bit mimari uyumluluğu.
Uygulama imzalama gereksinimleri.
Veri güvenliği beyanı.
Gizlilik politikası gereksinimleri.
Reklam ve reklam kimliği kuralları.
Çocuklara yönelik uygulama politikaları.
İçerik derecelendirmesi.
Kullanıcı verilerinin korunması.
Üçüncü taraf SDK gereksinimleri.
Uygulama kararlılığı ve kalite gereksinimleri.

Uygulamamın mevcut yapısıyla hangi gereksinimleri karşıladığını ve hangi konularda eksik bulunduğunu belirle.

Play Console'da manuel kontrol gerektiren konuları ayrıca listele. Erişimin olmayan bilgileri doğrulanmış gibi gösterme.

3. PERFORMANS VE OYUN OPTİMİZASYONU

Oyunun performansını analiz et.

Gereksiz bellek kullanımını tespit et.
Olası bellek sızıntılarını incele.
CPU ve GPU kullanımını değerlendir.
Pil tüketimini azaltabilecek iyileştirmeleri belirle.
Oyun açılış süresini optimize et.
Gereksiz arka plan işlemlerini kontrol et.
Animasyon ve ekran geçişlerini incele.
Düşük donanımlı Android cihazlarda oluşabilecek sorunları belirle.
Uygulama boyutunu gereksiz büyüten dosyaları tespit et.

Performans iyileştirmeleri mevcut oyun deneyimini değiştirmemelidir.

4. GÜVENLİK VE VERİ KORUMA

Uygulamanın güvenlik açıklarını kontrol et.
Hassas bilgilerin kaynak kodlarda bulunmadığını doğrula.
Yerel veri saklama yöntemlerini incele.
İnternet bağlantılarının güvenliğini değerlendir.
Kullanılan kütüphanelerin güvenlik durumunu kontrol et.
Android WebView kullanılıyorsa güvenlik yapılandırmasını incele.
Reklam SDK'larının veri toplama davranışlarını kontrol et.
Kullanıcı verilerinin gereksiz yere toplanmadığından emin ol.

5. GITHUB VE OTOMATİK DERLEME KONTROLLERİ

GitHub Actions yapılandırmasını incele.
Mevcut Dependabot güncelleme önerilerini değerlendir.
Güncellemelerin Android derleme sistemine etkisini kontrol et.
Kullanılan Java, Gradle ve Android Gradle Plugin sürümlerinin uyumluluğunu incele.
Derleme sırasında kullanılan gizli bilgilerin güvenliğini kontrol et.
Derleme hatalarını ve uyarılarını raporla.

6. TESTLER

Mümkün olan otomatik testleri çalıştır.

Özellikle:

Uygulama derleme testi.
Android Lint analizi.
Bağımlılık güvenlik kontrolü.
Oyun kayıt sistemi testi.
Ekran geçişleri.
Uygulamanın yeniden başlatılması.
İnternet bağlantısının kesilmesi.
Düşük bellek koşulları.
Uygulamanın arka plana alınması.

Gerçek cihaz veya emülatör erişimin yoksa ilgili testleri tamamlanmış olarak gösterme.

7. DÜZELTME KURALLARI

Mevcut çalışan oyunu koru.
Kullanıcıların kayıtlı oyun ilerlemesini silme.
Uygulama paket adını değiştirme.
Uygulama imzalama ayarlarını değiştirme.
Reklam sistemlerini izinsiz değiştirme.
Oyun mekaniklerini ve tasarımını değiştirme.
Herhangi bir veri kaybına neden olabilecek işlem yapma.
Güvenlik ve uyumluluk düzeltmelerini ayrı bir GitHub dalında hazırla.
Riskli değişikliklerde uygulamadan önce onayımı al.
Ana dala değişiklikleri benim onayım olmadan birleştirme.
Google Play Store'a otomatik yayın yapma.

8. SONUÇ RAPORU

Kontroller tamamlandığında Türkçe bir rapor hazırla.

Raporda şu başlıklar bulunsun:

✅ Başarıyla tamamlanan kontroller.
🔴 Kritik sorunlar.
🟠 Yüksek öncelikli sorunlar.
🟡 İyileştirme önerileri.
🔧 Yapılan kod düzeltmeleri.
📱 Android uyumluluk durumu.
🎮 Oyun performansı.
🛡️ Güvenlik değerlendirmesi.
🏪 Google Play Store uyumluluk durumu.
📋 Manuel yapılması gereken kontroller.

ÖNEMLİ: Ben programlama bilmiyorum. Tüm sonuçları sade Türkçe ile açıkla.

Gerçekten test etmediğin hiçbir özelliği başarılı olarak işaretleme.

Son olarak uygulamanın yeni bir sürümünü Google Play Store'a göndermeye hazır olup olmadığını değerlendir ve eksikleri açıkça belirt.
