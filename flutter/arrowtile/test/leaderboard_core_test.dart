// Faz B (1.4.0, docs/31): sıralama puanı, Play Games haftası, yerel durum ve gönderim planı (saf Dart).
import 'dart:convert';

import 'package:arrowtile/core/leaderboard.dart';
import 'package:flutter_test/flutter_test.dart';

const String _salt = '00112233445566778899aabbccddeeff';
String _newSalt() => 'ffeeddccbbaa99887766554433221100';

void main() {
  group('puan', () {
    test('kademe tabanı × yıldız (karar 2): 1–5 kolay, 6–10 orta, 11–15 zor, 16–20 aşırı zor; döngü 20 seviyede', () {
      expect(lbPoints(1, 3), 300);
      expect(lbPoints(5, 1), 100);
      expect(lbPoints(6, 2), 300);
      expect(lbPoints(11, 3), 600);
      expect(lbPoints(16, 3), 900);
      expect(lbPoints(21, 3), 300);
      expect(lbPoints(36, 1), 300);
      expect(lbPoints(3, 0), 0);
    });

    test('tekrar oynamada yalnızca fark; yıldız artmazsa 0 (karar 6)', () {
      expect(lbLevelDelta(16, 0, 3, false), 900);
      expect(lbLevelDelta(16, 1, 3, false), 600);
      expect(lbLevelDelta(16, 3, 3, false), 0);
      expect(lbLevelDelta(16, 3, 2, false), 0);
    });

    test('rahat modda farkın yarısı, aşağı yuvarlanır (karar 8)', () {
      expect(lbLevelDelta(6, 0, 1, true), 75);
      expect(lbLevelDelta(16, 0, 3, true), 450);
      expect(lbLevelDelta(6, 1, 2, true), 75);
    });

    test('geçmiş toplam ve en yüksek seviye mevcut yıldızlardan', () {
      final Map<int, int> stars = <int, int>{1: 3, 6: 2, 16: 1, 40: 0};
      expect(lbHistoricalTotal(stars), 300 + 300 + 300);
      expect(lbBestLevel(stars), 16);
      expect(lbBestLevel(<int, int>{}), 0);
    });
  });

  group('Play Games haftası (Pazar 07:00 UTC, karar 11)', () {
    test('sınırın hemen öncesi ve sonrası', () {
      final DateTime before = DateTime.utc(2026, 12, 6, 6, 59, 59);
      final DateTime at = DateTime.utc(2026, 12, 6, 7);
      expect(lbWeekStart(before), DateTime.utc(2026, 11, 29, 7));
      expect(lbWeekStart(at), DateTime.utc(2026, 12, 6, 7));
      expect(lbWeekKey(before), '2026-11-29');
      expect(lbWeekKey(at), '2026-12-06');
    });

    test('hafta içi her gün aynı etiket; yerel saat dilimi sonucu değiştirmez', () {
      for (int d = 0; d < 7; d++) {
        expect(lbWeekKey(DateTime.utc(2026, 12, 6, 7).add(Duration(days: d, hours: 3))), '2026-12-06');
      }
      expect(lbWeekKey(DateTime.utc(2026, 12, 13, 6, 59)), '2026-12-06');
      expect(lbWeekKey(DateTime.utc(2026, 12, 13, 7).toLocal()), '2026-12-13');
    });

    test('ay ve yıl geçişi', () {
      expect(lbWeekKey(DateTime.utc(2027, 1, 1, 12)), '2026-12-27');
      expect(lbWeekKey(DateTime.utc(2027, 1, 3, 8)), '2027-01-03');
    });

    test('geri sayım üç biçim (gün+saat / saat+dakika / dakika), dakika yukarı yuvarlanır', () {
      final DateTime next = DateTime.utc(2026, 12, 13, 7);
      WeekCountdown c = lbWeekCountdown(next.subtract(const Duration(days: 2, hours: 5, minutes: 10)));
      expect((c.d, c.h, c.m), (2, 5, null));
      c = lbWeekCountdown(next.subtract(const Duration(hours: 3, minutes: 20)));
      expect((c.d, c.h, c.m), (null, 3, 20));
      c = lbWeekCountdown(next.subtract(const Duration(minutes: 12, seconds: 30)));
      expect((c.d, c.h, c.m), (null, null, 13));
      c = lbWeekCountdown(next.subtract(const Duration(seconds: 5)));
      expect((c.d, c.h, c.m), (null, null, 1));
      c = lbWeekCountdown(next.subtract(const Duration(hours: 24)));
      expect((c.d, c.h, c.m), (1, 0, null));
    });
  });

  group('hesap özeti (karar 13)', () {
    test('aynı tuz + kimlik → aynı özet; farklı tuz veya kimlik → farklı; kimlik özette görünmez', () {
      final String a = lbAccountHash(_salt, 'player-A');
      expect(a, lbAccountHash(_salt, 'player-A'));
      expect(a, isNot(lbAccountHash(_salt, 'player-B')));
      expect(a, isNot(lbAccountHash(_newSalt(), 'player-A')));
      expect(a.contains('player'), isFalse);
      expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
    });
  });

  group('LbState', () {
    test('JSON gidiş-dönüş', () {
      final LbState s = LbState(
          salt: _salt, joined: true, acct: lbAccountHash(_salt, 'x'), init: true, weekKey: '2026-12-06', weekPts: 450, total: 9000, dirty: true, dirtyWeek: '2026-12-06');
      final LbState r = LbState.fromJson(jsonDecode(jsonEncode(s.toJson())), _newSalt);
      expect(jsonEncode(r.toJson()), jsonEncode(s.toJson()));
    });

    test('bozuk veri onarılır, oyun çökmez', () {
      for (final dynamic raw in <dynamic>[null, 42, 'x', <dynamic>[], <String, dynamic>{}]) {
        final LbState r = LbState.fromJson(raw, _newSalt);
        expect(r.salt, _newSalt());
        expect(r.joined, isFalse);
        expect(r.total, 0);
      }
      final LbState r = LbState.fromJson(<String, dynamic>{
        'salt': 'NOT-HEX',
        'joined': true,
        'acct': lbAccountHash(_salt, 'x'),
        'wk': 'dün',
        'wp': -5,
        'tot': 1e12,
        'dirty': 'evet',
        'dwk': 3,
      }, _newSalt);
      expect(r.salt, _newSalt());
      expect(r.acct, isNull, reason: 'tuz geçersizse eski özet anlamsız');
      expect(r.joined, isFalse, reason: 'özet yoksa katılım yeniden sorulur');
      expect(r.weekKey, '');
      expect(r.weekPts, 0);
      expect(r.total, kLbMaxTotal);
      expect(r.dirty, isFalse);
      expect(r.dirtyWeek, isNull);
    });

    test('ilk geçiş bir kez: toplam = yıldızların tam puanı; sonra tekrar hesaplanmaz', () {
      final LbState s = LbState(salt: _salt, joined: true);
      s.ensureInit(<int, int>{1: 3, 16: 3});
      expect(s.total, 1200);
      expect(s.dirty, isTrue);
      // karar 17a: katılmamış oyuncuda yerel puan hesaplanır ama gönderim kuyruğu oluşmaz
      final LbState u = LbState(salt: _salt)..ensureInit(<int, int>{1: 3});
      expect((u.total, u.dirty), (300, false));
      s.total = 5;
      s.ensureInit(<int, int>{1: 3, 16: 3, 17: 3});
      expect(s.total, 5);
    });

    test('award haftalık + toplamı artırır, hafta değişince haftalık sıfırlanır, toplam kalır', () {
      final LbState u = LbState(salt: _salt, init: true)..award(300, DateTime.utc(2026, 12, 6, 8));
      expect((u.total, u.dirty, u.dirtyWeek), (300, false, null), reason: 'katılmamış: kuyruk yok (karar 17a)');
      final LbState s = LbState(salt: _salt, init: true, joined: true);
      s.award(300, DateTime.utc(2026, 12, 6, 8));
      s.award(150, DateTime.utc(2026, 12, 7));
      expect((s.weekKey, s.weekPts, s.total), ('2026-12-06', 450, 450));
      expect(s.dirtyWeek, '2026-12-06');
      s.award(0, DateTime.utc(2026, 12, 13, 8));
      expect((s.weekKey, s.weekPts, s.total), ('2026-12-13', 0, 450));
    });

    test('sınırlar: haftalık 5.000.000, toplam 200.000.000', () {
      final LbState s = LbState(salt: _salt, init: true, weekKey: lbWeekKey(DateTime.utc(2026, 12, 7)), weekPts: kLbMaxWeekly - 1, total: kLbMaxTotal - 1);
      s.award(900, DateTime.utc(2026, 12, 7));
      expect(s.weekPts, kLbMaxWeekly);
      expect(s.total, kLbMaxTotal);
    });

    test('ilerlemeyi sıfırla: yerel puanlar 0, katılım korunur; yedek içe aktarma toplamı yıldızlardan yeniden hesaplar', () {
      final LbState s = LbState(salt: _salt, joined: true, acct: lbAccountHash(_salt, 'x'), init: true, weekPts: 900, total: 5000, dirty: true);
      s.onProgressReset(DateTime.utc(2026, 12, 7));
      expect((s.weekPts, s.total, s.dirty, s.joined), (0, 0, false, true));
      s.onBackupImported(<int, int>{16: 3, 1: 1});
      expect(s.total, 1000);
      expect(s.dirty, isTrue);
    });
  });

  group('gönderim planı', () {
    final DateTime now = DateTime.utc(2026, 12, 8);
    LbState joined() => LbState(salt: _salt, joined: true, acct: lbAccountHash(_salt, 'x'), init: true);

    test('katılmamış ya da değişiklik yoksa boş', () {
      final LbState s = LbState(salt: _salt, init: true, total: 500, dirty: true);
      expect(lbPlan(s, 10, now), isEmpty);
      final LbState j = joined()..total = 500;
      expect(lbPlan(j, 10, now), isEmpty);
    });

    test('bu haftanın değişikliği: üç tablo', () {
      final LbState s = joined()..award(900, now);
      s.total = 5000;
      expect(lbPlan(s, 37, now),
          const <LbSubmission>[LbSubmission(kLbWeekly, 900), LbSubmission(kLbTotal, 5000), LbSubmission(kLbBest, 37)]);
    });

    test('internetsiz kuyruk hafta geçtikten sonra gönderilirse haftalık puan atlanır (karar 13)', () {
      final LbState s = joined()..award(900, now);
      final DateTime later = DateTime.utc(2026, 12, 14);
      expect(lbPlan(s, 37, later), const <LbSubmission>[LbSubmission(kLbTotal, 900), LbSubmission(kLbBest, 37)]);
    });

    test('en yüksek seviye sınırı 999.999', () {
      final LbState s = joined()
        ..total = 1
        ..dirty = true;
      expect(lbPlan(s, 1200000, now).last, const LbSubmission(kLbBest, kLbMaxBest));
    });
  });

  test('binlik ayırıcı dile göre', () {
    expect(lbFmt(1234567, 'tr'), '1.234.567');
    expect(lbFmt(1234567, 'en'), '1,234,567');
    expect(lbFmt(1234567, 'ar'), '1,234,567');
    expect(lbFmt(1234567, 'ru'), '1 234 567');
    expect(lbFmt(999, 'de'), '999');
    expect(lbFmt(1000, 'id'), '1.000');
    expect(lbFmt(0, 'es'), '0');
  });
}
