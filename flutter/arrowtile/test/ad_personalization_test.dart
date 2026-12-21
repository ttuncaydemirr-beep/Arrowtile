import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:arrowtile/services/ad_personalization.dart';

void main() {
  tearDown(() => AdPersonalization.apply(ConsentStatus.unknown));

  test('rıza alınmadıysa (Türkiye: notRequired) reklam kişiselleştirilmez', () {
    for (final s in <ConsentStatus>[ConsentStatus.notRequired, ConsentStatus.required, ConsentStatus.unknown]) {
      AdPersonalization.apply(s);
      expect(AdPersonalization.request().nonPersonalizedAds, isTrue, reason: s.name);
    }
  });

  test('UMP rızası alındıysa kararı UMP/TCF verir (npa eklenmez)', () {
    AdPersonalization.apply(ConsentStatus.obtained);
    expect(AdPersonalization.request().nonPersonalizedAds, isFalse);
  });
}
