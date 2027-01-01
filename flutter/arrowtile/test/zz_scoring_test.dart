// TEST (ana dala girmez): puanlama sistemi — bağımsız hesapla karşılaştırma + rastgele uzun senaryolar + kenar durumlar.
import 'dart:math';

import 'package:arrowtile/core/economy.dart' as eco;
import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/save_data.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'zz_play_server.dart';

class Sim {
  Sim(this.srv);
  final ZzPlay srv;
  late SaveData save;
  late LeaderboardController lb;
  Future<void> boot() async {
    final SaveStore s = await SaveStore.open();
    save = s.load('tr');
    lb = LeaderboardController(store: s, api: srv, stars: () => save.stars, clock: srv.clock);
  }

  /// Uygulama kapanıp açıldı: bellek gider, yalnız diske yazılanlar kalır.
  Future<void> restart() async {
    lb.store.save(save);
    final SharedPreferences p = await SharedPreferences.getInstance();
    final Map<String, Object> disk = <String, Object>{for (final String k in p.getKeys()) k: p.get(k)!};
    // eski süreç öldü: dispose çağrılmaz
    SharedPreferences.setMockInitialValues(disk);
    await boot();
  }

  int finish(int id, int stars, bool relaxed) {
    final int prev = save.stars[id] ?? 0;
    eco.completeLevel(save, id, stars, relaxed);
    final int p = lb.award(id, prev, stars, relaxed);
    lb.store.save(save);
    return p;
  }

  void import(String code) {
    final Map<int, int> before = Map<int, int>.of(save.stars);
    save = eco.importCode(save, code)!;
    lb.onBackupImported(before: before);
    lb.store.save(save);
  }

  void reset() {
    save = eco.resetProgress(save);
    lb.onProgressReset();
    lb.store.save(save);
  }
}

Future<Sim> fresh(ZzPlay srv) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final Sim s = Sim(srv);
  await s.boot();
  return s;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DateTime t = DateTime.utc(2027, 1, 2, 12);
  setUp(() => t = DateTime.utc(2027, 1, 2, 12));

  test('ZZ1 puan tablosu: 5.000 seviye × her yıldız geçişi × normal/rahat', () async {
    int n = 0;
    for (int id = 1; id <= 5000; id++) {
      for (int prev = 0; prev <= 3; prev++) {
        for (int st = 1; st <= 3; st++) {
          for (final bool r in <bool>[false, true]) {
            expect(lbLevelDelta(id, prev, st, r), zzPts(id, prev, st, r), reason: 'seviye $id $prev→$st rahat=$r');
            n++;
          }
        }
      }
    }
    // ignore: avoid_print
    print('ZZ1 karşılaştırma: $n');
  });

  test('ZZ2 uygulama yolu: 100 seviye bitir, tekrar oyna, günlük bulmaca', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppController app = await AppController.create(adsPlatform: FakePlatform(), playGames: ZzPlay(DateTime.now));
    final Random r = Random(7);
    final Map<int, int> my = <int, int>{};
    int total = 0;
    void play(int id) {
      final int st = 1 + r.nextInt(3);
      final int e = zzPts(id, my[id] ?? 0, st, false);
      app.finishLevel(id, st, false);
      if (st > (my[id] ?? 0)) my[id] = st;
      total += e;
      expect(app.lastLbPts, e);
      expect(app.lb.total, total);
      expect(app.save.stars[id], my[id]);
    }

    for (int id = 1; id <= 100; id++) {
      play(id);
    }
    for (int k = 0; k < 300; k++) {
      play(1 + r.nextInt(100));
    }
    // normal modda toplam her zaman yıldızların tam puanına eşit olmalı
    expect(total, my.entries.fold<int>(0, (int a, MapEntry<int, int> e) => a + zzBase(e.key) * e.value));
    app.finishDaily(app.today(), 3);
    expect(app.lb.total, total);
    expect(app.lb.best, 100);
    app.dispose();
  });

  test('ZZ3 400 rastgele oyuncu × 150 adım: telefon puanı ve Play puanı bağımsız hesapla aynı', () async {
    int steps = 0, finishes = 0, restarts = 0, offl = 0, weeks = 0, resets = 0, zeroDirty = 0;
    for (int seed = 0; seed < 400; seed++) {
      final Random r = Random(seed);
      t = DateTime.utc(2027, 1, 2, 12).add(Duration(minutes: r.nextInt(20000)));
      final ZzPlay srv = ZzPlay(() => t);
      final Sim s = await fresh(srv);
      await s.lb.start();
      final Map<int, int> my = <int, int>{};
      int total = 0, week = 0, wk = zzWeek(t), top = 0;
      int expPlay = 0; // Play'de olması gereken en yüksek toplam
      final bool withReset = seed % 4 == 0;
      for (int k = 0; k < 150; k++) {
        steps++;
        final int op = r.nextInt(100);
        if (op < 55) {
          final int id = r.nextInt(3) > 0 ? top + 1 : 1 + r.nextInt(top + 1);
          final bool rel = r.nextInt(5) == 0;
          final int st = rel ? 1 + r.nextInt(2) : 1 + r.nextInt(3);
          final int e = zzPts(id, my[id] ?? 0, st, rel);
          expect(s.finish(id, st, rel), e);
          if (st > (my[id] ?? 0)) my[id] = st;
          if (id > top) top = id;
          total += e;
          week += e;
          finishes++;
        } else if (op < 70) {
          t = t.add(Duration(minutes: r.nextInt(3 * 24 * 60)));
          if (zzWeek(t) != wk) {
            wk = zzWeek(t);
            week = 0;
            weeks++;
          }
        } else if (op < 78) {
          srv.online = !srv.online;
          offl++;
        } else if (op < 86) {
          await s.lb.refresh();
        } else if (op < 92) {
          await s.restart();
          await s.lb.start();
          restarts++;
        } else if (op < 96) {
          if (s.lb.joined) {
            await pumpEventQueue();
            s.lb.leave();
          } else {
            await s.lb.join();
    await pumpEventQueue();
          }
        } else if (op < 97 && withReset) {
          await s.lb.refresh();
          await pumpEventQueue();
          if (s.lb.joined && srv.online) expPlay = max(expPlay, total);
          s.reset();
          my.clear();
          total = week = top = 0;
          resets++;
        }
        if (r.nextBool()) await pumpEventQueue(times: 3);
        expect(s.lb.total, total, reason: 'tohum $seed adım $k toplam');
        expect(s.lb.weekPts, week, reason: 'tohum $seed adım $k haftalık');
        expect(s.lb.best, top, reason: 'tohum $seed adım $k en yüksek seviye');
      }
      // sonunda internet var ve katılmış: Play ile telefon eşitlenmeli
      srv.online = true;
      await pumpEventQueue();
      if (!s.lb.joined) await s.lb.join();
      await pumpEventQueue();
      await s.lb.refresh();
      await pumpEventQueue();
      final int pTot = srv.value(kLbTotal), pWeek = srv.value(kLbWeekly, span: LbSpan.week), pBest = srv.value(kLbBest);
      if (withReset) {
        expect(pTot, greaterThanOrEqualTo(max(total, expPlay)), reason: 'tohum $seed');
      } else {
        expect(pTot, total, reason: 'tohum $seed Play toplam');
        expect(pWeek, week, reason: 'tohum $seed Play haftalık');
        expect(pBest, top, reason: 'tohum $seed Play seviye');
        await s.lb.loadBoard(LbKind.all);
        if (total > 0) expect(s.lb.boards[LbKind.all]!.mine!.value, total);
      }
      if (total > 0) {
        expect(s.lb.st.dirty, isFalse, reason: 'tohum $seed kuyruk boş');
      } else if (s.lb.st.dirty) {
        zeroDirty++;
      }

    }
    // ignore: avoid_print
    print('ZZ3 adım $steps, seviye $finishes, kapat-aç $restarts, internet değişimi $offl, hafta geçişi $weeks, sıfırlama $resets; puanı 0 iken bekleyen işaret $zeroDirty');
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('ZZ4 hafta sınırı: Pazar 06:59:59 / 07:00 UTC', () async {
    t = DateTime.utc(2027, 1, 3, 6, 59, 59);
    final ZzPlay srv = ZzPlay(() => t);
    final Sim s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    s.finish(1, 3, false);
    await pumpEventQueue();
    expect(s.lb.weekPts, 300);
    expect(srv.value(kLbWeekly, span: LbSpan.week), 300);
    t = DateTime.utc(2027, 1, 3, 7);
    expect(s.lb.weekPts, 0);
    s.finish(2, 2, false);
    await pumpEventQueue();
    expect(s.lb.weekPts, 200);
    expect(srv.value(kLbWeekly, span: LbSpan.week), 200);
    expect(srv.value(kLbTotal), 500);
  });

  // ---- şüpheli durumlar: sonuç YAZDIRILIR (hata mı karar mı, raporda)
  test('ZZ5 bulgu ölçümü', () async {
    void out(String m) => print('ZZ5 $m'); // ignore: avoid_print
    // a) rahat mod + yedek kodu
    ZzPlay srv = ZzPlay(() => t);
    Sim s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    for (int id = 1; id <= 20; id++) {
      s.finish(id, 2, true);
    }
    await pumpEventQueue();
    final int before = s.lb.total;
    s.import(eco.exportCode(s.save));
    await pumpEventQueue();
    out('a rahat 20 seviye: önce $before, aynı yedek yüklenince ${s.lb.total}, Play ${srv.value(kLbTotal)}');

    // b) saat ileri alınıp geri getirilirse
    srv = ZzPlay(() => t);
    s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    s.finish(16, 3, false);
    await pumpEventQueue();
    final int w0 = s.lb.weekPts;
    final DateTime real = t;
    t = real.add(const Duration(days: 8));
    final int w1 = s.lb.weekPts;
    t = real;
    final int w2 = s.lb.weekPts;
    s.finish(1, 3, false);
    await pumpEventQueue();
    out('b saat +8 gün ve geri: haftalık $w0 → $w1 → $w2; +300 sonrası telefon ${s.lb.weekPts}, Play ${srv.value(kLbWeekly, span: LbSpan.week)}, olması gereken ${w0 + 300}; toplam ${s.lb.total}');

    // c) iki telefon, aynı hesap
    srv = ZzPlay(() => t);
    s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    s.finish(1, 3, false);
    s.finish(2, 3, false);
    await pumpEventQueue();
    s = await fresh(srv); // ikinci telefon
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    s.finish(1, 3, false);
    await pumpEventQueue();
    out('c ikinci telefon: telefonda ${s.lb.total}, Play ${srv.value(kLbTotal)}');

    // d) sıfırla → yeniden oyna
    srv = ZzPlay(() => t);
    s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    for (int id = 1; id <= 10; id++) {
      s.finish(id, 3, false);
    }
    await pumpEventQueue();
    final int p0 = srv.value(kLbTotal);
    s.reset();
    s.finish(1, 3, false);
    await pumpEventQueue();
    await s.lb.loadBoard(LbKind.all);
    out('d sıfırla: Play önce $p0, sonra ${srv.value(kLbTotal)}, telefonda ${s.lb.total}, kartta ${s.lb.boards[LbKind.all]!.mine!.value}');

    // e) rahat modda bitir, sonra normalde 3 yıldız
    s = await fresh(ZzPlay(() => t));
    s.finish(16, 2, true);
    s.finish(16, 3, false);
    out('e aşırı zor: önce rahat 2 yıldız, sonra normal 3 yıldız → ${s.lb.total} (baştan normal: ${zzPts(16, 0, 3, false)})');

    // f) eski yedeği yükle, aynı seviyeleri yeniden bitir → haftalık şişer mi
    srv = ZzPlay(() => t);
    s = await fresh(srv);
    final String empty = eco.exportCode(s.save);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    for (int round = 0; round < 3; round++) {
      for (int id = 1; id <= 5; id++) {
        s.finish(id, 3, false);
      }
      s.import(empty);
    }
    await pumpEventQueue();
    out('f boş yedeği 3 kez yükleyip aynı 5 seviye: haftalık ${s.lb.weekPts} (doğrusu 1500), Play toplam ${srv.value(kLbTotal)}');

    // g) sıfırla + yeniden oyna ile haftalık: Play en yükseği tutar
    srv = ZzPlay(() => t);
    s = await fresh(srv);
    await s.lb.start();
    await s.lb.join();
    await pumpEventQueue();
    for (int round = 0; round < 3; round++) {
      for (int id = 1; id <= 5; id++) {
        s.finish(id, 3, false);
      }
      await pumpEventQueue();
      s.reset();
    }
    out('g 3 kez sıfırlayıp aynı 5 seviye: Play haftalık ${srv.value(kLbWeekly, span: LbSpan.week)}, toplam ${srv.value(kLbTotal)}');
  });
}
