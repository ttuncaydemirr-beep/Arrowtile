// 1.3.0 (sahip kararı 1 Aralık 2026): herkese açık destek e-postası destek@demirgamesstudio.com.
// Ayarlar'daki destek satırı ve gizlilik ekranındaki mailto bağlantısı AppInfo.supportEmail'i kullanır; eski kişisel adres
// uygulama kaynağında ve çevirilerde geçmemeli.
import 'dart:io';

import 'package:arrowtile/config/ads_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('destek e-postası yeni adres', () {
    expect(AppInfo.supportEmail, 'destek@demirgamesstudio.com');
  });

  test('eski kişisel adres lib/ altında hiçbir dosyada yok', () {
    const String old = 'nilkaren' '.tuncay' '.demir'; // depo taraması boş kalsın diye parçalı
    for (final FileSystemEntity f in Directory('lib').listSync(recursive: true)) {
      if (f is! File) continue;
      if (!(f.path.endsWith('.dart') || f.path.endsWith('.arb'))) continue;
      expect(f.readAsStringSync().contains(old), isFalse, reason: f.path);
    }
  });

  test('ayarlar ve gizlilik ekranı adresi AppInfo.supportEmail üzerinden kullanıyor', () {
    for (final String p in <String>['lib/ui/screens/settings_screen.dart', 'lib/ui/screens/privacy_screen.dart']) {
      final String s = File(p).readAsStringSync();
      expect(s, contains('AppInfo.supportEmail'), reason: p);
    }
  });
}
