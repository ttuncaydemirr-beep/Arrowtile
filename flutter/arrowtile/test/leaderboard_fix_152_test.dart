// 1.5.2: (1) telefonun saati ileri/geri alınıp düzeltilince haftalık puan geri gelir; (2) yedek kodu rahat moddaki yarım puanı tama çevirmez.
import 'dart:convert';

import 'package:arrowtile/core/economy.dart' as eco;
import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/save_data.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _real = DateTime.utc(2026, 12, 8, 12); // Salı
const LbBoot _b = LbBoot(5, 1000000000);
LbBoot _shift(Duration d, [int boot = 5]) => LbBoot(boot, _b.off + d.inMilliseconds);
LbState _fresh() => LbState(salt: 'a' * 32, init: true, joined: true)..onBoot(_b, _real);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('saat değişimi', () {
    for (final int d in <int>[8, 20, -8]) {
      test('saat $d gün oynatılıp düzeltilince puan geri gelir, arada kazanılan da eklenir', () {
        final LbState s = _fresh()..award(900, _real);
        final DateTime t = _real.add(Duration(days: d));
        expect(s.onBoot(_shift(Duration(days: d)), t), isFalse);
        expect(s.weekPts, 0);
        s.award(300, t);
        s
          ..dirty = false
          ..dirtyWeek = null;
        expect(s.onBoot(_b, _real.add(const Duration(minutes: 5))), isTrue);
        expect((s.weekPts, s.total, s.dirty, s.dirtyWeek), (1200, 1200, true, lbWeekKey(_real)));
        expect(s.stash, isNull);
        expect(s.onBoot(_b, _real), isFalse, reason: 'ikinci kez eklenmez');
        expect(s.weekPts, 1200);
      });
    }

    test('gün gün ve birden çok hafta ileri alınıp geri getirilir', () {
      final LbState s = _fresh()..award(900, _real);
      for (int d = 1; d <= 25; d++) {
        final DateTime t = _real.add(Duration(days: d));
        s
          ..onBoot(_shift(Duration(days: d)), t)
          ..award(100, t);
      }
      s.onBoot(_b, _real);
      expect(s.weekPts, 900 + 2500);
      expect(s.weekPts, s.total);
    });

    test('olağan hafta geçişi: sıfırlanır; saati geri almak geçen haftanın puanını getirmez', () {
      final LbState s = _fresh()..award(900, _real);
      final DateTime next = _real.add(const Duration(days: 7));
      s
        ..onBoot(_b, next)
        ..award(200, next);
      expect(s.weekPts, 200);
      s.onBoot(_shift(const Duration(days: -7)), next.subtract(const Duration(days: 7)));
      expect(s.weekPts, 0, reason: 'hile: geçen haftanın 900 puanı gelmemeli');
      s.onBoot(_b, next);
      expect(s.weekPts, 200, reason: 'bu haftanınki geri gelir');
    });

    test('telefon arada yeniden açıldıysa / konum okunamadıysa eski davranış', () {
      final LbState s = _fresh()..award(900, _real);
      s.onBoot(_shift(const Duration(days: 8), 6), _real.add(const Duration(days: 8)));
      expect(s.onBoot(const LbBoot(6, 1000000000), _real), isFalse);
      expect(s.weekPts, 0);
      final LbState n = LbState(salt: 'a' * 32, init: true)..award(900, _real);
      n.rollWeek(_real.add(const Duration(days: 8)));
      n.rollWeek(_real);
      expect((n.weekPts, n.stash), (0, null));
    });

    test('ilerlemeyi sıfırla: kenardaki puan geri gelmez', () {
      final LbState s = _fresh()..award(900, _real);
      final DateTime t = _real.add(const Duration(days: 8));
      s
        ..onBoot(_shift(const Duration(days: 8)), t)
        ..onProgressReset(t)
        ..onBoot(_b, _real);
      expect(s.weekPts, 0);
    });

    test('kayıt: gidiş-dönüş; eski kayıt ve bozuk değer sorun çıkarmaz', () {
      final LbState s = _fresh()
        ..acct = lbAccountHash('a' * 32, 'x')
        ..award(900, _real);
      s.onBoot(_shift(const Duration(days: 8)), _real.add(const Duration(days: 8)));
      final LbState r = LbState.fromJson(jsonDecode(jsonEncode(s.toJson())), () => 'b' * 32);
      expect(jsonEncode(r.toJson()), jsonEncode(s.toJson()));
      r.onBoot(_b, _real);
      expect(r.weekPts, 900);
      for (final dynamic bad in <dynamic>[5, 'x', <dynamic>[], <dynamic>['2026-12-06', 'a', 1, 2], <dynamic>['dün', 5, 1, 2], <dynamic>['2026-12-06', 5, null, 2]]) {
        final LbState q = LbState.fromJson(<String, dynamic>{'wb': bad, 'ws': bad, 'wk': '2026-12-06', 'wp': 70, 'tot': 80}, () => 'b' * 32);
        expect((q.weekPts, q.total), (70, 80));
      }
    });

    test('denetleyici: saat değişir, uygulama kapanıp açılır, saat düzelir → Play\'e doğru puan gider', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      DateTime t = _real;
      LbBoot b = _b;
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final SaveStore store = await SaveStore.open();
      LeaderboardController make() =>
          LeaderboardController(store: store, api: api, stars: () => <int, int>{16: 3}, clock: () => t, bootInfo: () async => b);
      LeaderboardController lb = make();
      await lb.start();
      await lb.join();
      await pumpEventQueue();
      lb.award(16, 0, 3, false);
      await pumpEventQueue();
      t = _real.add(const Duration(days: 8));
      b = _shift(const Duration(days: 8));
      lb = make();
      expect(lb.weekPts, 0);
      await lb.start();
      await pumpEventQueue();
      t = _real;
      b = _b;
      api.submitted.clear();
      await lb.refresh();
      await pumpEventQueue();
      expect(lb.weekPts, 900);
      lb.award(1, 0, 3, false);
      await pumpEventQueue();
      expect(api.submitted.where(((String, int) e) => e.$1 == kLbWeekly).last.$2, 1200);
      expect(lb.st.dirty, isFalse);
    });

    test('denetleyici: hafta uygulama açıkken döner, sonra saat değişip düzelir → yeni haftanın puanı kaybolmaz', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      DateTime t = _real;
      LbBoot b = _b;
      final LeaderboardController lb = LeaderboardController(
          store: await SaveStore.open(), api: FakePlayGames(), stars: () => <int, int>{}, clock: () => t, bootInfo: () async => b);
      await lb.start();
      await pumpEventQueue();
      final DateTime next = _real.add(const Duration(days: 7));
      t = next;
      lb.award(16, 0, 3, false);
      await pumpEventQueue();
      t = next.add(const Duration(days: 8));
      b = _shift(const Duration(days: 8));
      await lb.refresh();
      await pumpEventQueue();
      expect(lb.weekPts, 0);
      t = next;
      b = _b;
      await lb.refresh();
      await pumpEventQueue();
      expect(lb.weekPts, 900);
    });
  });

  group('yedek kodu ve rahat mod', () {
    Future<AppController> boot() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      return AppController.create(adsPlatform: FakePlatform(), playGames: FakePlayGames());
    }

    test('kendi yedeğini geri yüklemek toplamı değiştirmez; sıfırlayıp ya da yeni telefonda yükleyince de aynı', () async {
      AppController app = await boot();
      for (int id = 1; id <= 20; id++) {
        app.finishLevel(id, 2, true);
      }
      expect(app.lb.total, 3750);
      final String code = app.exportBackupCode();
      expect(app.importBackup(code), isTrue);
      expect(app.lb.total, 3750);
      app.resetAll();
      expect(app.importBackup(code), isTrue);
      expect(app.lb.total, 3750);
      app.dispose();
      app = await boot();
      expect(app.importBackup(code), isTrue);
      expect(app.lb.total, 3750);
      expect(app.save.stars.length, 20);
      app.dispose();
    });

    test('eski kod (puan alanı yok): aynı yıldızlar → toplam aynı; farklı yıldızlar → eskisi gibi tam puan', () async {
      final AppController app = await boot();
      app.finishLevel(1, 2, true);
      final String old = eco.exportCode(app.save);
      expect(eco.codePoints(old), isNull);
      expect(app.importBackup(old), isTrue);
      expect(app.lb.total, 100);
      app.finishLevel(2, 3, false);
      expect(app.importBackup(old), isTrue);
      expect(app.lb.total, 200);
      app.dispose();
    });

    test('kodla oynanmış puan: yıldızların tam puanını aşamaz, yarısının altına inemez; kod eski biçimle uyumlu', () {
      final SaveData s = SaveData.defaults('tr')..stars[16] = 3;
      for (final (int, int) c in <(int, int)>[(999999, 900), (0, 450), (600, 600)]) {
        final String code = eco.exportCode(s, points: c.$1);
        expect(eco.parseCode(code, 'tr')!.toJson(), s.toJson());
        final LbState l = LbState(salt: 'a' * 32, init: true)..onBackupImported(s.stars, points: eco.codePoints(code));
        expect(l.total, c.$2);
      }
      expect(eco.codePoints('bozuk'), isNull);
    });
  });
}
