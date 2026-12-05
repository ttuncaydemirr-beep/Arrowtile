// 1.3.0 mağaza ekran görüntüsü ayarı (SHOT_PRESOLVE) yalnızca debug derlemesinde çalışır, yayında derleme sırasında atılır.
// Bu test kaynak düzeyinde garantileri denetler; ikili düzeyde kanıt CI'da: yayın APK'sının libapp.so'sunda "SHOTMODE-PRESOLVE" yok.
import 'dart:io';

import 'package:arrowtile/config/shot_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('varsayılan: tanım verilmezse kapalı (testler ve normal derlemeler)', () {
    expect(kShotPresolvePct, 0);
    expect(kShotPresolve, isFalse);
  });

  test('bayrak derleme zamanı sabiti ve kReleaseMode ile kapanıyor', () {
    final String src = File('lib/config/shot_config.dart').readAsStringSync();
    expect(src, contains("const int kShotPresolvePct = int.fromEnvironment('SHOT_PRESOLVE');"));
    expect(src, contains('const bool kShotPresolve = !kReleaseMode && kShotPresolvePct > 0;'));
  });

  test('oyun ekranı ayarı yalnız kShotPresolve ile çağırıyor; başka yerde kullanılmıyor', () {
    final String game = File('lib/ui/screens/game_screen.dart').readAsStringSync();
    expect(RegExp(r'_shotPresolve\(\)').allMatches(game).length, 2, reason: 'bir tanım + bir çağrı');
    expect(game, contains('} else if (kShotPresolve) {\n      _shotPresolve();'));
    // lib/ altında başka hiçbir dosya ayarı kullanmıyor
    for (final FileSystemEntity f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('shot_config.dart') || f.path.endsWith('game_screen.dart')) continue;
      expect(f.readAsStringSync().contains('kShotPresolve'), isFalse, reason: f.path);
    }
  });
}
