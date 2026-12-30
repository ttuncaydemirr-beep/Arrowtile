// 1.4.5 sıralama düzeltmesi (DURUM 29 Aralık "sıralama puanı araştırması 2"):
//  1. Kart telefondaki puanı sıralama puanı gibi göstermez; Play'in tuttuğu puan sıra yoksa da atılmaz
//  2. Kartta bağlı Play Games hesabı yazar
//  3. "Sıralamadan ayrıl" sonrası başka hesapla katılınca puan sessizce gitmez, sorulur
//  4. Gönderim sürerken ayrılma / hesap değişimi: eski gönderim durur, yeni hesabın "gönderilmedi" işaretini silmez
//  5. Hesap doğrulanamadıysa "profil gizli" denmez; doğrulanınca tablo yeniden yüklenir
//  6. Eski yedek içe aktarılıp aynı yıldızlar yeniden kazanılırsa haftalık puan iki kez sayılmaz
import 'dart:async';
import 'dart:convert';

import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _now = DateTime.utc(2026, 12, 29, 12);
const PgPlayer _b = PgPlayer('player-B', 'Oyuncu B');

/// Her gönderimin hangi hesap açıkken yapıldığını da kaydeder.
class _Pg extends FakePlayGames {
  final List<(String, String, int)> sent = <(String, String, int)>[];
  Completer<void>? playerGate;

  @override
  Future<bool> submit(String board, int value) async {
    final String who = me?.id ?? '-';
    final bool ok = await super.submit(board, value);
    if (ok) sent.add((who, board, value));
    return ok;
  }

  @override
  Future<PgPlayer?> player() async {
    if (playerGate != null) await playerGate!.future;
    return super.player();
  }
}

Future<LeaderboardController> _ctl(FakePlayGames api, {Map<int, int>? stars, Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = stars ?? <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

Future<void> _settle() async {
  for (int i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('3. ayrılıp başka hesapla katılma', () {
    test('başka hesap: puan gitmez, sorulur; "evet" derse gider', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      lb.leave();
      api
        ..me = _b
        ..sent.clear();
      expect(await lb.join(), isFalse);
      await _settle();
      expect(lb.joined, isFalse);
      expect(lb.changedName, 'Oyuncu B');
      expect(api.sent, isEmpty, reason: 'sorulmadan yeni hesaba gitmemeli');
      lb.acceptChangedAccount();
      await _settle();
      expect(lb.joined, isTrue);
      expect(api.sent, contains(('player-B', kLbTotal, 1200)));
    });

    test('uygulama yeniden açılsa da hatırlanır; aynı hesap sorulmadan katılır', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController first = await _ctl(api);
      await first.join();
      await _settle();
      first.leave();
      final String raw = (await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!;
      expect(raw.contains('player-A'), isFalse, reason: 'yalnız özet saklanır');
      final LeaderboardController other = await _ctl(_Pg()
        ..authenticated = true
        ..me = _b, prefs: <String, Object>{SaveStore.lbKey: raw});
      expect(other.joined, isFalse);
      expect(await other.join(), isFalse);
      expect(other.changedName, 'Oyuncu B');
      final LeaderboardController same = await _ctl(_Pg()..authenticated = true, prefs: <String, Object>{SaveStore.lbKey: raw});
      expect(await same.join(), isTrue);
      expect(same.changedName, isNull);
    });
  });

  group('4. gönderim sürerken hesap değişimi', () {
    test('ayrılınca sıradaki tablolar gönderilmez', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitGate = Completer<void>();
      final LeaderboardController lb = await _ctl(api);
      lb.award(17, 0, 3, false);
      await lb.join();
      await _settle(); // ilk tablo kapıda
      lb.leave();
      api.submitGate!.complete();
      await _settle();
      expect(api.sent.length, 1, reason: 'yalnız başlamış olan gönderim tamamlanır');
      expect(lb.st.dirty, isFalse, reason: 'karar 17c: ayrılınca bekleyen gönderim kesilir');
      expect(lb.sendFailed, isFalse);
      // yeniden katılınca hiçbir puan kaybolmaz: üç tablo da baştan gönderilir
      final int before = api.sent.length;
      expect(await lb.join(), isTrue);
      await _settle();
      expect(api.sent.length - before, 3);
      expect(lb.st.dirty, isFalse);
    });

    test('eski gönderim yeni hesabın işaretini silmez; yeni hesaba tam gönderim yapılır, tablo ondan sonra yüklenir', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitGate = Completer<void>();
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      lb.leave();
      api.me = _b;
      expect(await lb.join(), isFalse);
      lb.acceptChangedAccount();
      final Future<void> load = lb.loadBoard(LbKind.all);
      await _settle();
      expect(api.topCalls, isEmpty);
      api.submitGate!.complete();
      await load;
      await _settle();
      final List<String> toB = <String>[
        for (final (String who, String board, int _) in api.sent)
          if (who == 'player-B') board,
      ];
      expect(toB, containsAll(<String>[kLbTotal, kLbBest]));
      expect(lb.st.dirty, isFalse);
      expect(lb.boards[LbKind.all], isNotNull);
    });

    test('hesap okunamazsa süren gönderim durur', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitGate = Completer<void>();
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      api.me = null;
      unawaited(lb.refresh());
      await _settle();
      api.submitGate!.complete();
      await _settle();
      expect(api.sent.length, 1);
      expect(lb.st.dirty, isTrue);
    });
  });

  group('5. doğrulanmamış hesap', () {
    test('kimlik okunamadı → "doğrulanamadı"; doğrulanınca tablo yenilenir ve kendi satırın bulunur', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..rows = const <LbRow>[LbRow(1, 'Oyuncu A', 5000, 'player-A')];
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      api.me = null;
      await lb.refresh();
      await lb.loadBoard(LbKind.all);
      expect(lb.boards[LbKind.all]!.meIndex, isNull);
      expect(lb.missingReason(LbKind.all), LbMissing.unverified);
      api.me = const PgPlayer('player-A', 'Oyuncu A');
      await lb.refresh();
      await _settle();
      expect(lb.boards[LbKind.all]!.meIndex, 0);
      expect(lb.missingReason(LbKind.all), LbMissing.none);
    });

    test('doğrulama sürerken açıklama gösterilmez; sürerken ayrılınca hesap geri yazılmaz', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController first = await _ctl(api);
      await first.join();
      await _settle();
      final String raw = (await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!;
      final _Pg api2 = _Pg()
        ..authenticated = true
        ..playerGate = Completer<void>();
      final LeaderboardController lb = await _ctl(api2, prefs: <String, Object>{SaveStore.lbKey: raw});
      unawaited(lb.refresh());
      await _settle();
      await lb.loadBoard(LbKind.all);
      expect(lb.verifying, isTrue);
      expect(lb.missingReason(LbKind.all), LbMissing.none);
      lb.leave();
      api2.playerGate!.complete();
      await _settle();
      expect(lb.verifying, isFalse);
      expect(lb.playerName, isNull);
      expect(lb.changedName, isNull);
      expect(api2.sent, isEmpty);
    });
  });

  group('denetçi bulguları', () {
    test('üst üste iki doğrulama aynı yanıtı bekler; doğrulama sürerken puan gönderilmez, sonra gönderilir', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      api
        ..sent.clear()
        ..playerCalls = 0
        ..playerGate = Completer<void>();
      unawaited(lb.refresh());
      unawaited(lb.refresh());
      await _settle();
      lb.award(17, 0, 3, false);
      await _settle();
      expect(api.sent, isEmpty);
      api.playerGate!.complete();
      await _settle();
      expect(api.playerCalls, 1);
      expect(lb.playerName, 'Oyuncu A');
      expect(api.sent.map(((String, String, int) e) => e.$2), contains(kLbTotal));
      expect(lb.st.dirty, isFalse);
    });

    test('önceki hesap için süren tablo yüklemesi yeni hesapta görünmez', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await _settle();
      final Future<void> old = lb.loadBoard(LbKind.all);
      lb.leave();
      await old;
      await _settle();
      expect(lb.boards, isEmpty);
    });
  });

  group('6. yedek içe aktarma ve haftalık puan', () {
    test('geri düşen yıldızlar yeniden kazanılınca yalnız toplam artar; gerçekten yeni yıldız haftalığa da yazılır', () async {
      final Map<int, int> stars = <int, int>{1: 3};
      final LeaderboardController lb = await _ctl(FakePlayGames(), stars: stars);
      expect(lb.award(2, 0, 2, false), 200);
      stars[2] = 2;
      expect(lb.weekPts, 200);
      final Map<int, int> before = Map<int, int>.of(stars);
      stars.remove(2); // eski yedek: 2. seviye yok
      lb.onBackupImported(before: before);
      expect(lb.total, 300);
      expect(lb.weekPts, 200, reason: 'kazanılmış haftalık puan silinmez');
      expect(lb.award(2, 0, 3, false), 300);
      stars[2] = 3;
      expect(lb.total, 600);
      expect(lb.weekPts, 300, reason: 'yalnız 3. yıldız yeni (+100)');
    });

    test('kayıt: gidiş-dönüş, bozuk girdiler atlanır, yeni yedek ve sıfırlama temizler', () {
      final LbState s = LbState(salt: 'a' * 32);
      s.onBackupImported(<int, int>{1: 1}, before: <int, int>{1: 3, 2: 2});
      expect(s.credited, <int, int>{1: 3, 2: 2});
      final LbState r = LbState.fromJson(jsonDecode(jsonEncode(s.toJson())), () => 'b' * 32);
      expect(r.credited, <int, int>{1: 3, 2: 2});
      expect(LbState.fromJson(<String, dynamic>{'cr': <String, dynamic>{'x': 2, '-1': 3, '5': 9, '7': 2, '8': 'a'}}, () => 'b' * 32).credited, <int, int>{7: 2});
      expect(LbState.fromJson(<String, dynamic>{'cr': 5}, () => 'b' * 32).credited, isEmpty);
      r.onBackupImported(<int, int>{1: 3, 2: 1}, before: <int, int>{1: 1});
      expect(r.credited, <int, int>{2: 2});
      r.onProgressReset(_now);
      expect(r.credited, isEmpty);
      expect(LbState(salt: 'a' * 32).toJson().containsKey('cr'), isFalse);
    });

    test('uygulama yolu: yedek al → seviye bitir → yedeği yükle → aynı seviyeyi bitir', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final AppController app = await AppController.create(adsPlatform: FakePlatform(), playGames: FakePlayGames());
      app.finishLevel(1, 3, false);
      final String code = app.exportBackupCode();
      app.finishLevel(2, 3, false);
      final int week = app.lb.weekPts;
      final int total = app.lb.total;
      expect(app.importBackup(code), isTrue);
      app.finishLevel(2, 3, false);
      expect(app.lb.weekPts, week);
      expect(app.lb.total, total);
      app.dispose();
    });
  });

  group('1 ve 2. kart', () {
    Finder k(String s) => find.byKey(ValueKey<String>(s));

    Future<AppController> boot(WidgetTester t, _Pg pg, {String lang = 'tr', Size size = const Size(412, 915), double scale = 1.0}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = lang;
      await t.pumpWidget(
        AppScope(
          controller: app,
          child: MaterialApp(
            navigatorKey: app.navKey,
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const MenuScreen(),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 400));
      app.lb.award(16, 0, 3, false); // 900 puan
      await t.runAsync(() => app.lb.join());
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      return app;
    }

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));

    testWidgets('CEO ekranı: sıra yok → puan "Bu telefonda" diye yazar, bağlı hesap görünür', (WidgetTester t) async {
      await boot(t, _Pg()..authenticated = true);
      expect(find.text('–'), findsOneWidget);
      expect(find.text(tr.lbPts('900')), findsNothing, reason: 'telefondaki puan sıralama puanı gibi yazılmamalı');
      expect(t.widget<Text>(k('lb-on-phone')).data, 'Bu telefonda: 900 Puan');
      expect(t.widget<Text>(k('lb-account')).data, 'Bağlı hesap: Oyuncu A');
      expect(k('lb-on-play'), findsNothing);
      expect(k('lb-why-hidden'), findsOneWidget);
      await end(t);
    });

    testWidgets('Play puanı tutuyor ama sıra yok (rank 0): iki puan ayrı yazılır, "#0" ve kendi satırı çıkmaz', (WidgetTester t) async {
      await boot(
        t,
        _Pg()
          ..authenticated = true
          ..myRank = const LbMine(0, 500),
      );
      expect(find.text('–'), findsOneWidget);
      expect(find.text('#0'), findsNothing);
      expect(t.widget<Text>(k('lb-on-play')).data, 'Play Games’te: 500 Puan');
      expect(k('lb-on-phone'), findsOneWidget);
      expect(k('lb-gap'), findsNothing);
      expect(k('lb-row-me'), findsNothing);
      expect(k('lb-why-hidden'), findsOneWidget);
      await end(t);
    });

    testWidgets('sıra varsa yalnız Play puanı; telefondaki puan satırı yok', (WidgetTester t) async {
      await boot(
        t,
        _Pg()
          ..authenticated = true
          ..myRank = const LbMine(7, 900),
      );
      expect(find.text('#7'), findsOneWidget);
      expect(k('lb-on-phone'), findsNothing);
      expect(k('lb-account'), findsOneWidget);
      await end(t);
    });

    testWidgets('hesap doğrulanamadı → açıklama + Yeniden Dene; düzelince kalkar', (WidgetTester t) async {
      final _Pg pg = _Pg()..authenticated = true;
      final AppController app = await boot(t, pg);
      pg.me = null;
      await t.runAsync(() => app.lb.refresh());
      await t.pump();
      expect(k('lb-why-unverified'), findsOneWidget);
      expect(k('lb-account'), findsNothing);
      pg.me = const PgPlayer('player-A', 'Oyuncu A');
      await t.tap(k('lb-why-retry'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(k('lb-why-unverified'), findsNothing);
      expect(k('lb-account'), findsOneWidget);
      await end(t);
    });

    testWidgets('ekran açıkken hesap değişti → düğme "farklı hesap" sorusunu açar', (WidgetTester t) async {
      final _Pg pg = _Pg()..authenticated = true;
      final AppController app = await boot(t, pg);
      pg.me = _b;
      await t.runAsync(() => app.lb.refresh());
      await t.pump();
      expect(k('lb-why-changed'), findsOneWidget);
      app.lb.boards.clear(); // tablo hiç yüklenmemiş olsa da düğme görünür
      expect(app.lb.missingReason(LbKind.level), LbMissing.changed);
      expect(k('lb-why-unverified'), findsNothing);
      await t.tap(k('lb-why-retry'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-account-changed'), findsOneWidget);
      await t.tap(k('lb-acct-yes'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.playerName, 'Oyuncu B');
      await end(t);
    });

    for (final String lang in kLangs) {
      testWidgets('taşma yok: kart $lang 320x568 yazı 1.3×', (WidgetTester t) async {
        final List<String> overflow = <String>[];
        final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails d) {
          if (d.exceptionAsString().contains('overflowed')) {
            overflow.add(d.exceptionAsString().split('\n').first);
            return;
          }
          prev?.call(d);
        };
        addTearDown(() => FlutterError.onError = prev);
        await boot(
          t,
          _Pg()
            ..authenticated = true
            ..me = const PgPlayer('player-A', 'ÇokUzunBirPlayGamesOyuncuAdı123456')
            ..myRank = const LbMine(0, 199999999),
          lang: lang,
          size: const Size(320, 568),
          scale: 1.3,
        );
        expect(k('lb-on-play'), findsOneWidget);
        await end(t);
        FlutterError.onError = prev;
        expect(overflow, isEmpty, reason: overflow.join('\n'));
      });
    }
  });
}
