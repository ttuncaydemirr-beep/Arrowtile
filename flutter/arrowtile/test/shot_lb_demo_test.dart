// Mağaza görüntüsü 7. kare: örnek sıralama verisi (SHOT_LB_DEMO) yalnızca debug çekim derlemesinde, yayında derleme sırasında atılır.
// Kaynak düzeyinde garantiler burada; ikili düzeyde kanıt CI'da: yayın APK'sının libapp.so'sunda "SHOTMODE-LBDEMO" yok.
import 'dart:io';

import 'package:arrowtile/config/shot_lb_demo.dart';
import 'package:arrowtile/core/leaderboard.dart' show kLbBest, kLbTotal, kLbWeekly;
import 'package:arrowtile/services/play_games_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('varsayılan: tanım verilmezse kapalı (testler ve normal derlemeler)', () {
    expect(kShotLbDemo, isFalse);
  });

  test('bayrak derleme zamanı sabiti ve kReleaseMode ile kapanıyor', () {
    final String src = File('lib/config/shot_lb_demo.dart').readAsStringSync();
    expect(src, contains("const bool kShotLbDemo = !kReleaseMode && bool.fromEnvironment('SHOT_LB_DEMO');"));
  });

  test('örnek kaynak yalnız main.dart içinde, kShotLbDemo dalında kuruluyor', () {
    final String main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('kShotLbDemo ? ShotLbDemoApi() : null'));
    for (final FileSystemEntity f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('shot_lb_demo.dart') || f.path.endsWith('main.dart')) continue;
      final String s = f.readAsStringSync();
      expect(s.contains('ShotLbDemoApi') || s.contains('kShotLbDemo'), isFalse, reason: f.path);
    }
  });

  test('8 dilin her birinde 20 benzersiz uydurma ad', () {
    expect(kShotLbNames.keys.toSet(), <String>{'tr', 'en', 'de', 'ar', 'es', 'pt', 'ru', 'id'});
    kShotLbNames.forEach((String lang, List<String> names) {
      expect(names.length, 20, reason: lang);
      expect(names.toSet().length, 20, reason: '$lang: tekrarlanan ad');
      for (final String n in names) {
        expect(n.trim(), isNotEmpty, reason: lang);
        expect(n.length, lessThanOrEqualTo(16), reason: '$lang: $n uzun');
      }
    });
  });

  test('tablolar azalan, Play Games sınırları içinde; kendi satır listede yerinde', () async {
    final ShotLbDemoApi api = ShotLbDemoApi()..lang = () => 'tr';
    for (final String board in <String>[kLbWeekly, kLbTotal, kLbBest]) {
      final List<LbRow> rows = (await api.top(board, LbSpan.week, 20))!;
      expect(rows.length, 20);
      for (int i = 0; i < rows.length; i++) {
        expect(rows[i].rank, i + 1);
        if (i > 0) expect(rows[i].value, lessThan(rows[i - 1].value), reason: board);
      }
      final LbMine mine = (await api.mine(board, LbSpan.week))!;
      final LbRow mineRow = rows[kShotLbMyRank - 1];
      expect(mine.rank, mineRow.rank);
      expect(mine.value, mineRow.value);
      expect(mineRow.name, kShotLbNames['tr']!.last);
      expect(rows.where((LbRow r) => r.name == kShotLbNames['tr']!.last).length, 1);
    }
    expect((await api.player())!.name, kShotLbNames['tr']!.last);
    expect(await api.submit(kLbWeekly, 1), isTrue);
  });
}
