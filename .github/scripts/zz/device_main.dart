// TEST (ana dala girmez): sanal telefonda oyunu gerçek dokunuşlarla oynar, her seviye sonunda ekrandaki puanı bağımsız hesapla karşılaştırır.
// Play Games yerine bellekteki taklit; reklam yerine sahte platform. Aşama 1 → zorla kapat → Aşama 2.
import 'dart:convert';

import 'package:arrowtile/app.dart';
import 'package:arrowtile/core/engine.dart';
import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/models.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/screens/map_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:arrowtile/ui/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/fake_ads_platform.dart';
import '../test/zz_play_server.dart';

void say(String m) => debugPrintSynchronously('ZZ|$m');
int bad = 0, good = 0;
void check(String what, Object? got, Object? want) {
  if (got == want) {
    good++;
    say('OK|$what = $got');
  } else {
    bad++;
    say('HATA|$what: çıkan $got, beklenen $want');
  }
}

const String kExp = 'zz.expect';
late AppController app;
late ZzPlay srv;
final Map<int, int> my = <int, int>{};
int total = 0, week = 0;

Future<void> wait(WidgetTester t, int ms) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsedMilliseconds < ms) {
    await t.pump(const Duration(milliseconds: 40));
  }
}

Future<bool> until(WidgetTester t, bool Function() f, [int ms = 20000]) async {
  final Stopwatch sw = Stopwatch()..start();
  while (sw.elapsedMilliseconds < ms) {
    if (f()) return true;
    await t.pump(const Duration(milliseconds: 40));
  }
  return f();
}

Future<void> shot(WidgetTester t, String n) async {
  await wait(t, 700);
  say('SHOT|$n');
  await wait(t, 1900);
}

Finder btn(String label) => find.byWidgetPredicate((Widget w) => w is AppButton && w.label == label);

Future<void> tapBtn(WidgetTester t, Finder f, String what) async {
  if (!await until(t, () => f.evaluate().isNotEmpty)) {
    say('SHOT|hata');
    await wait(t, 1500);
    throw StateError('düğme yok: $what');
  }
  await wait(t, 350);
  await t.ensureVisible(f.first);
  await wait(t, 100);
  await t.tap(f.first);
  await wait(t, 300);
}

dynamic gs(WidgetTester t) => t.state(find.byType(GameScreen).last);

Future<void> tapArrow(WidgetTester t, Level lv, int i) async {
  final Finder board = find.byKey(const ValueKey<String>('board-clip'));
  final Rect r = t.getRect(board.last);
  Offset? p;
  for (int k = 0; k < 2 && p == null; k++) {
    for (final List<int> c in lv.arrows[i].cells.reversed) {
      final Offset q = gs(t).debugBoardPoint(c[0] + 0.5, c[1] + 0.5) as Offset;
      if (q.dx < 6 || q.dy < 60 || q.dx > r.width - 6 || q.dy > r.height - 6) continue;
      if ((gs(t).debugHitTest(q.dx, q.dy) as (int, List<int>?)).$1 == i) {
        p = q;
        break;
      }
    }
    if (p == null && k == 0) {
      final Finder fit = find.byKey(const ValueKey<String>('btn-fit'));
      if (fit.evaluate().isNotEmpty) {
        await t.tap(fit.last);
        await wait(t, 450);
      }
    }
  }
  if (p == null) {
    final List<int> c = lv.arrows[i].cells.last;
    p = gs(t).debugBoardPoint(c[0] + 0.5, c[1] + 0.5) as Offset;
  }
  await t.tapAt(r.topLeft + p);
}

/// Açık seviyeyi [crash] çarpmayla çözer.
Future<void> solve(WidgetTester t, Level lv, int crash, {bool relaxed = false, Future<void> Function()? beforeLast}) async {
  final Game g = Game(lv, relaxed: relaxed);
  await until(t, () => find.byType(GameScreen).evaluate().length == 1);
  await wait(t, 600);
  for (int c = 0; c < crash; c++) {
    int i = -1;
    for (int k = 0; k < lv.arrows.length; k++) {
      if (g.alive[k] && !g.canExit(k)) i = k;
    }
    if (i < 0) throw StateError('çarpacak ok yok');
    await tapArrow(t, lv, i);
    g.tap(i);
    await wait(t, 1100);
  }
  while (!g.isWon) {
    final int i = g.hint();
    if (g.remaining() == 1 && beforeLast != null) await beforeLast();
    final int want = g.remaining() - 1;
    bool ok = false;
    for (int k = 0; k < 12 && !ok; k++) {
      await tapArrow(t, lv, i);
      ok = await until(t, () => (gs(t).debugRemaining as int) == want, 450);
    }
    if (!ok) throw StateError('seviye ${lv.id} ok $i çıkmadı, kalan ${gs(t).debugRemaining}');
    g.tap(i);
    await wait(t, 130);
  }
}

String? endPts(WidgetTester t) {
  final Finder f = find.byKey(const ValueKey<String>('end-pts'));
  if (f.evaluate().isEmpty) return null;
  return t.widget<Text>(find.descendant(of: f, matching: find.byType(Text)).first).data;
}

/// Seviye sonu: ekrandaki "+N Puan", telefondaki toplam/haftalık, Play'deki değerler.
Future<void> verifyEnd(WidgetTester t, int id, int stars, {bool relaxed = false, bool joined = true, bool online = true, String? name}) async {
  await until(t, () => find.byKey(const ValueKey<String>('cel-msg')).evaluate().isNotEmpty);
  await wait(t, 400);
  final int e = zzPts(id, my[id] ?? 0, stars, relaxed);
  if (stars > (my[id] ?? 0)) my[id] = stars;
  total += e;
  week += e;
  final String tag = 'Seviye $id ($stars yıldız${relaxed ? ', rahat' : ''})';
  check('$tag ekrandaki puan', endPts(t), e == 0 ? null : '+${lbFmt(e, 'tr')} Puan');
  check('$tag toplam', app.lb.total, total);
  check('$tag haftalık', app.lb.weekPts, week);
  check('$tag yıldız kaydı', app.save.stars[id], my[id]);
  if (joined && online) {
    await wait(t, 200);
    check('$tag Play toplam', srv.value(kLbTotal), total);
    check('$tag Play haftalık', srv.value(kLbWeekly, span: LbSpan.week), week);
    check('$tag Play en yüksek seviye', srv.value(kLbBest), my.keys.reduce((int a, int b) => a > b ? a : b));
  }
  if (name != null) await shot(t, name);
}

Future<void> toMenu(WidgetTester t) async {
  app.navKey.currentState!.popUntil((Route<dynamic> r) => r.isFirst);
  await wait(t, 600);
}

Future<void> open(WidgetTester t, int id) async {
  startLevel(app.navKey.currentContext!, id);
  await until(t, () => find.byType(GameScreen).evaluate().isNotEmpty);
}

Future<void> boot(WidgetTester t) async {
  srv = ZzPlay(DateTime.now, others: <String, int>{'Oyuncu-1': 12000, 'Oyuncu-2': 9000, 'Oyuncu-3': 4000, 'Oyuncu-4': 700});
  app = await AppController.create(adsPlatform: FakePlatform(), playGames: srv);
  app.setLang('tr');
  await t.pumpWidget(ArrowtileApp(controller: app));
  await wait(t, 3500);
}

Future<void> phase1(WidgetTester t) async {
  await boot(t);
  check('İlk açılış toplam', app.lb.total, 0);
  check('İlk açılışta katılım sorusu yok', app.lb.shouldAsk, false);
  await shot(t, '01_ana_menu');
  await tapBtn(t, btn('Oyna'), 'Oyna');
  await until(t, () => find.byType(GameScreen).evaluate().isNotEmpty);
  await shot(t, '02_seviye1');
  await solve(t, app.getLevel(1)!, 0);
  await verifyEnd(t, 1, 3, joined: false, name: '03_seviye1_sonu');
  check('Katılmadan Play\'e gönderim', srv.log.length, 0);
  await tapBtn(t, btn('Harita'), 'Harita');
  await shot(t, '04_harita');
  await toMenu(t);
  await until(t, () => find.byKey(const ValueKey<String>('lb-ask-yes')).evaluate().isNotEmpty);
  await shot(t, '05_katilim_sorusu');
  await tapBtn(t, find.byKey(const ValueKey<String>('lb-ask-yes')), 'Katıl');
  await wait(t, 800);
  check('Katıldı', app.lb.joined, true);
  check('Katılınca eski puan gönderildi', srv.value(kLbTotal), total);
  await tapBtn(t, btn('Devam: Seviye 2'), 'Devam');

  const Map<int, int> crash = <int, int>{4: 1, 5: 2, 9: 1, 10: 2, 14: 1, 15: 2, 18: 1, 19: 2};
  for (int id = 2; id <= 20; id++) {
    if (id == 12) srv.online = false;
    if (id == 14) srv.online = true;
    final int c = crash[id] ?? 0;
    await solve(t, app.getLevel(id)!, c);
    final int stars = 3 - c;
    await verifyEnd(t, id, stars,
        online: srv.online, name: const <int, String>{6: '06_orta_sonu', 11: '07_zor_sonu', 16: '08_asiri_zor_sonu', 19: '09_bir_yildiz'}[id]);
    if (id == 13) {
      check('İnternetsizken Play eski puanda', srv.value(kLbTotal) < total, true);
      check('İnternetsizken puan bekliyor', app.lb.st.dirty, true);
    }
    if (id < 20) {
      await tapBtn(t, btn('Sonraki Seviye'), 'Sonraki');
      await until(t, () => find.byKey(const ValueKey<String>('cel-msg')).evaluate().isEmpty);
    }
  }
  await tapBtn(t, btn('Harita'), 'Harita');
  await toMenu(t);

  // sıralama ekranı
  await tapBtn(t, find.byKey(const ValueKey<String>('menu-lb')), 'Sıralama');
  await until(t, () => app.lb.boards[LbKind.week] != null);
  check('Sıralama haftalık kart değeri', app.lb.boards[LbKind.week]?.mine?.value, week);
  check('Ekranda haftalık puan yazıyor', find.textContaining(lbFmt(week, 'tr')).evaluate().isNotEmpty, true);
  await shot(t, '10_siralama_hafta');
  await tapBtn(t, find.byKey(const ValueKey<String>('lbs-all')), 'Tüm zamanlar');
  await until(t, () => app.lb.boards[LbKind.all] != null);
  check('Sıralama toplam kart değeri', app.lb.boards[LbKind.all]?.mine?.value, total);
  check('Kendi satırı bir kez', find.byKey(const ValueKey<String>('lb-row-me')).evaluate().length, 1);
  await shot(t, '11_siralama_toplam');
  await tapBtn(t, find.byKey(const ValueKey<String>('lbt-level')), 'Seviye');
  await until(t, () => app.lb.boards[LbKind.level] != null);
  check('Sıralama seviye değeri', app.lb.boards[LbKind.level]?.mine?.value, 20);
  await shot(t, '12_siralama_seviye');
  await toMenu(t);

  // tekrar oynama
  await open(t, 4);
  await solve(t, app.getLevel(4)!, 0);
  await verifyEnd(t, 4, 3, name: '13_tekrar_fark');
  await toMenu(t);
  await open(t, 16);
  await solve(t, app.getLevel(16)!, 1);
  await verifyEnd(t, 16, 2, name: '14_tekrar_puansiz');
  await toMenu(t);

  // rahat mod
  app.navKey.currentState!.push(fadeRoute<void>(const SettingsScreen()));
  await wait(t, 600);
  await shot(t, '15_ayarlar');
  await tapBtn(t, find.text('Rahat Mod'), 'Rahat Mod');
  check('Rahat mod açıldı', app.save.relaxed, true);
  await toMenu(t);
  await open(t, 21);
  await solve(t, app.getLevel(21)!, 0, relaxed: true);
  await verifyEnd(t, 21, 2, relaxed: true, name: '16_rahat_mod');
  app.setRelaxed(false);
  await toMenu(t);
  await open(t, 21);
  await solve(t, app.getLevel(21)!, 0);
  await verifyEnd(t, 21, 3);
  await toMenu(t);

  // günlük bulmaca
  startDaily(app.navKey.currentContext!);
  await until(t, () => find.byType(GameScreen).evaluate().isNotEmpty, 60000);
  final Level? d = await app.dailyLevel(app.today());
  await wait(t, 500);
  await solve(t, d!, 0);
  await wait(t, 1500);
  check('Günlük bulmaca toplamı değiştirmedi', app.lb.total, total);
  await shot(t, '17_gunluk_bulmaca');
  await toMenu(t);

  app.navKey.currentState!.push(fadeRoute<void>(const ShopScreen()));
  await shot(t, '18_magaza');
  await toMenu(t);
  app.navKey.currentState!.push(fadeRoute<void>(const MapScreen()));
  await shot(t, '19_harita_son');
  await toMenu(t);

  // seviye biter bitmez uygulamayı zorla kapat
  await open(t, 22);
  final SharedPreferences p = await SharedPreferences.getInstance();
  await solve(t, app.getLevel(22)!, 0, beforeLast: () async {
    my[22] = 3;
    total += 300;
    week += 300;
    await p.setString(kExp,
        jsonEncode(<String, dynamic>{'t': total, 'w': week, 's': <String, int>{for (final MapEntry<int, int> e in my.entries) '${e.key}': e.value}}));
  });
  await until(t, () => app.lb.total == total);
  say('KILL|toplam ${app.lb.total}');
  await wait(t, 60000);
}

Future<void> phase2(WidgetTester t, Map<String, dynamic> e) async {
  await boot(t);
  total = e['t'] as int;
  week = e['w'] as int;
  (e['s'] as Map<String, dynamic>).forEach((String k, dynamic v) => my[int.parse(k)] = v as int);
  check('Zorla kapatıp açınca toplam', app.lb.total, total);
  check('Zorla kapatıp açınca haftalık', app.lb.weekPts, week);
  check('Zorla kapatıp açınca en yüksek seviye', app.lb.best, 22);
  check('Zorla kapatıp açınca yıldızlar', app.save.stars.toString(), (Map<int, int>.fromEntries(my.entries.toList()..sort((MapEntry<int, int> a, MapEntry<int, int> b) => a.key - b.key))).toString());
  check('Zorla kapatıp açınca katılım', app.lb.joined, true);
  await shot(t, '20_yeniden_acilis');
  await tapBtn(t, btn('Devam: Seviye 23'), 'Devam 23');
  await until(t, () => find.byType(GameScreen).evaluate().isNotEmpty);
  await solve(t, app.getLevel(23)!, 1);
  await verifyEnd(t, 23, 2, name: '21_seviye23');
  await toMenu(t);
  // 1.5.2: telefonun gerçek saati değiştirilir
  Future<void> clock(int days) async {
    say('CLOCK|$days');
    await Future<void>.delayed(const Duration(seconds: 15));
    await wait(t, 2500);
  }

  final String real = lbWeekKey(DateTime.now());
  await clock(8);
  check('Saat 8 gün ileri: hafta değişti', lbWeekKey(DateTime.now()) != real, true);
  check('Saat ileri: haftalık', app.lb.weekPts, 0);
  await open(t, 24);
  await solve(t, app.getLevel(24)!, 0);
  await until(t, () => find.byKey(const ValueKey<String>('cel-msg')).evaluate().isNotEmpty);
  await toMenu(t);
  total += 300;
  week += 300;
  check('Saat ileri: haftalık yeni puan', app.lb.weekPts, 300);
  await clock(-8);
  check('Saat düzeldi: hafta', lbWeekKey(DateTime.now()), real);
  check('Saat düzeldi: haftalık geri geldi', app.lb.weekPts, week);
  check('Saat düzeldi: toplam', app.lb.total, total);
  check('Saat düzeldi: Play haftalık', srv.value(kLbWeekly, span: LbSpan.week), week);
  // yedek kodu: toplam değişmemeli (içinde rahat modda kazanılmış puan var)
  app.setRelaxed(true);
  await open(t, 25);
  await solve(t, app.getLevel(25)!, 0, relaxed: true);
  await until(t, () => find.byKey(const ValueKey<String>('cel-msg')).evaluate().isNotEmpty);
  await toMenu(t);
  total += 100;
  check('Rahat seviye 25 toplam', app.lb.total, total);
  final String code = app.exportBackupCode();
  app.importBackup(code);
  check('Yedek geri yüklenince toplam', app.lb.total, total);
  app.resetAll();
  app.importBackup(code);
  check('Sıfırla + yedek toplam', app.lb.total, total);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('zz', (WidgetTester t) async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? e = p.getString(kExp);
    say('BASLA|aşama ${e == null ? 1 : 2}');
    try {
      if (e == null) {
        await phase1(t);
      } else {
        await phase2(t, jsonDecode(e) as Map<String, dynamic>);
      }
      final dynamic ex = t.takeException();
      if (ex != null) check('Hata fırlamadı', '$ex', null);
    } catch (x, st) {
      bad++;
      say('HATA|akış durdu: $x');
      say('IZ|${st.toString().split('\n').take(8).join(' <- ')}');
    }
    say('BITTI|doğru $good, hata $bad');
  });
}
