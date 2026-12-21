// Kişiselleştirilmiş reklam kapısı.
// Google'ın onay formu (UMP) yalnız AEA/BK/İsviçre'de rıza toplar. Rıza alınmamış yerlerde (Türkiye dahil:
// durum notRequired) reklam isteği kişiselleştirilmemiş (npa) gider. Rıza alındıysa tercihi UMP/TCF uygular.
// Durum okunana kadar ya da okunamazsa güvenli varsayılan: kişiselleştirilmemiş.
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdPersonalization {
  AdPersonalization._();

  static bool _consentObtained = false;

  /// Yalnız UMP formuyla alınmış rıza sayılır.
  static bool allowedFor(ConsentStatus status) => status == ConsentStatus.obtained;

  /// UMP durumunu okur. Reklam isteğinden ÖNCE beklenmelidir.
  static Future<void> refresh() async {
    try {
      apply(await ConsentInformation.instance.getConsentStatus());
    } catch (_) {
      _consentObtained = false;
    }
  }

  static void apply(ConsentStatus status) => _consentObtained = allowedFor(status);

  /// Uygulamadaki bütün reklam istekleri buradan geçer.
  static AdRequest request() => AdRequest(nonPersonalizedAds: !_consentObtained);
}
