// 1.4.6 düzeltmeleri (bütünsel inceleme, CEO onayı 30 Aralık 2026):
//  1. Aynı ipucu oku için ikinci kez jeton / ücretsiz hak alınmaz
//  2. Tahta oyun alanının dışına (kalpler, jeton) çizilmez
//  3. "Seviye hazırlanıyor" kapatılırsa bitmiş oyun ekranında kilitlenmez, haritaya dönülür
//  4. Can için reklam açılırken "Tekrar Dene" / "Harita" kapalı; jeton reklamı açılırken pencere kapatılamaz
//  6. "Baştan Başla" tahtadan ok çıkmışsa önce sorar
import 'dart:io';

import 'package:arrowtile/core/engine.dart';
import 'package:arrowtile/core/levelgen.dart';
import 'package:arrowtile/core/models.dart';
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/screens/map_screen.dart';
import 'package:arrowtile/ui/tokens.dart' show kAppFont, kAppFontFallback;
import 'package:arrowtile/ui/widgets.dart' show AppButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));

/// Gerçek yazı tipi: test yazı tipinin kare harfleri haritadaki bölüm başlığını yapay olarak taşırır.
Future<void> _fonts() async {
  final FontLoader l = FontLoader(kAppFont);
  for (final String f in <String>['Regular', 'Medium', 'SemiBold', 'Bold']) {
    l.addFont(Future<ByteData>.value(ByteData.sublistView(File('assets/fonts/ReadexPro-$f.ttf').readAsBytesSync())));
  }
  await l.load();
}

Future<AppController> _open(WidgetTester t, Level lv, {FakePlatform? ads}) async {
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.runAsync(_fonts);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0;
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: ads ?? FakePlatform())))!;
  app.save
    ..lang = 'en'
    ..unlocked = lv.id
    ..coins = 300
    ..freeHints = 0;
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      navigatorKey: app.navKey,
      theme: ThemeData(fontFamily: kAppFont, fontFamilyFallback: kAppFontFallback),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const Scaffold(body: SizedBox.expand()),
    ),
  ));
  app.navKey.currentState!.push(fadeRoute<void>(GameScreen(level: lv)));
  await _settle(t);
  return app;
}

Future<void> _settle(WidgetTester t, [int ms = 600]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder get _board => find.byWidgetPredicate((Widget w) => w is CustomPaint && w.painter is BoardPainter);
dynamic _st(WidgetTester t) => t.state(find.byType(GameScreen));

/// Oku gövdesinin görünen bir hücresinden (balonun altında kalmayan en alttaki) dokunarak oynatır.
Future<void> _tapArrow(WidgetTester t, Level lv, int i) async {
  final List<int> q = lv.arrows[i].cells.reduce((List<int> a, List<int> b) => b[1] > a[1] ? b : a);
  final Offset p = _st(t).debugBoardPoint(q[0] + 0.5, q[1] + 0.5) as Offset;
  await t.tapAt(t.getTopLeft(_board) + p);
  await _settle(t, 1500);
}

AppButton _btn(WidgetTester t, String label) =>
    t.widget<AppButton>(find.byWidgetPredicate((Widget w) => w is AppButton && w.label.startsWith(label)));

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 25));
}

int _blocked(Level lv) {
  final Game g = Game(lv);
  return List<int>.generate(lv.arrows.length, (int i) => i).firstWhere((int i) => !g.canExit(i));
}

void main() {
  tearDown(() => BoardModel.testClock = null);

  testWidgets('1. aynı ok için ikinci ipucu ücretsiz; ok çıkınca yeni ipucu ücretli', (WidgetTester t) async {
    final Level lv = makeLevel(25).toLevel();
    final AppController app = await _open(t, lv);
    Future<void> hint() async {
      await t.tap(find.text(_en.gameHint));
      await _settle(t, 300);
    }

    await hint();
    expect(app.save.coins, 250);
    await hint();
    expect(app.save.coins, 250, reason: 'ipucu ekrandayken yeniden ücret yok');
    await _settle(t, 3500); // gösterim bitti
    await hint();
    expect(app.save.coins, 250, reason: 'ödenmiş ok yeniden gösterilir');
    final int i = bestHint(lv, List<bool>.filled(lv.arrows.length, true));
    final int before = _st(t).debugRemaining as int;
    await _tapArrow(t, lv, i);
    expect(_st(t).debugRemaining, before - 1);
    await hint();
    expect(app.save.coins, 200, reason: 'yeni ok = yeni ipucu');
    // yeniden başlatınca ilk ok (ödenmişti) yine ücretsiz gösterilir
    await t.tap(find.text(_en.gameRestart));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey<String>('restart-yes')));
    await _settle(t);
    await hint();
    expect(app.save.coins, 200, reason: 'aynı ok için ikinci kez ücret yok');
    await _end(t);
  });

  testWidgets('1b. ücretsiz hak da ikinci kez harcanmaz', (WidgetTester t) async {
    final Level lv = makeLevel(25).toLevel();
    final AppController app = await _open(t, lv);
    app.save.freeHints = 2;
    await t.tap(find.text(_en.gameHint));
    await _settle(t, 300);
    await t.tap(find.text(_en.gameHint));
    await _settle(t, 300);
    expect(app.save.freeHints, 1);
    expect(app.save.coins, 300);
    await _end(t);
  });

  testWidgets('2. tahta çizimi oyun alanına kırpılır', (WidgetTester t) async {
    await _open(t, makeLevel(176).toLevel());
    final Finder clip = find.byKey(const ValueKey<String>('board-clip'));
    expect(find.descendant(of: clip, matching: _board), findsOneWidget);
    expect(t.widget<ClipRect>(clip).clipBehavior, isNot(Clip.none));
    expect(t.getRect(clip), t.getRect(_board));
    expect(t.getRect(clip).top, greaterThanOrEqualTo(t.getRect(find.byIcon(Icons.favorite).first).bottom),
        reason: 'oyun alanı kalplerin altında başlar');
    await _end(t);
  });

  testWidgets('3. "hazırlanıyor" kapatılırsa haritaya dönülür (bitmiş ekranda kilitlenmez)', (WidgetTester t) async {
    final AppController app = await _open(t, makeLevel(25).toLevel());
    app.save.unlocked = 400;
    startLevel(t.element(find.byType(GameScreen)), 300, replace: true).ignore();
    await _settle(t);
    expect(find.text(_en.gamePreparing), findsOneWidget);
    await t.tapAt(const Offset(5, 5)); // pencerenin dışına dokun
    await _settle(t);
    expect(find.text(_en.gamePreparing), findsNothing);
    expect(find.byType(MapScreen), findsOneWidget, reason: 'üretim bitmeden de haritaya dönülür');
    expect(find.byType(GameScreen), findsNothing);
    // üretim arkada bitince oyun ekranı kendiliğinden açılmaz, harita kapanmaz
    for (int k = 0; k < 40 && app.getLevel(300) == null; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await _settle(t, 300);
    }
    expect(app.getLevel(300), isNotNull);
    await _settle(t);
    expect(find.byType(MapScreen), findsOneWidget);
    expect(find.byType(GameScreen), findsNothing);
    await _end(t);
  });

  testWidgets('4. can reklamı açılırken diğer düğmeler kapalı, reklam gelmezse yeniden açılır', (WidgetTester t) async {
    final FakePlatform ads = FakePlatform()
      ..rewardedOk = false
      ..loadOk = false;
    final Level lv = makeLevel(25).toLevel();
    final AppController app = await _open(t, lv, ads: ads);
    final int b = _blocked(lv);
    for (int k = 0; k < 3; k++) {
      await _tapArrow(t, lv, b);
    }
    expect(find.text(_en.gameOutOfLivesTitle), findsOneWidget);
    ads.hangLoad = true;
    _btn(t, _en.adsWatchLife).onTap!();
    await t.pump(const Duration(milliseconds: 50)); // bekleme penceresi (300 ms) henüz açılmadı
    expect(app.rewardBusy, isTrue);
    expect(_btn(t, _en.gameRetry).onTap, isNull);
    expect(_btn(t, _en.gameToMap).onTap, isNull);
    expect(_btn(t, _en.adsWatchLife).onTap, isNull);
    await _settle(t, 12000); // yükleme süresi doldu
    expect(app.rewardBusy, isFalse);
    expect(_btn(t, _en.gameRetry).onTap, isNotNull);
    expect(_btn(t, _en.gameToMap).onTap, isNotNull);
    await _end(t);
  });

  testWidgets('4b. jeton reklamı açılırken "Jetonun yetmiyor" penceresi geri tuşuyla kapanmaz', (WidgetTester t) async {
    final FakePlatform ads = FakePlatform()
      ..rewardedOk = false
      ..hangLoad = true;
    final AppController app = await _open(t, makeLevel(25).toLevel(), ads: ads);
    app.save.coins = 0;
    await t.tap(find.text(_en.gameHint));
    await _settle(t);
    expect(find.text(_en.gameLowCoinsTitle), findsOneWidget);
    _btn(t, _en.adsWatchCoins(50)).onTap!();
    await t.pump(const Duration(milliseconds: 50));
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 100));
    expect(_btn(t, _en.commonClose).onTap, isNull);
    await _settle(t, 12000);
    expect(find.text(_en.gameLowCoinsTitle), findsOneWidget);
    expect(_btn(t, _en.commonClose).onTap, isNotNull);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.text(_en.gameLowCoinsTitle), findsNothing, reason: 'reklam bitince pencere yine kapatılabilir');
    await _end(t);
  });

  testWidgets('6. "Baştan Başla": ok çıkmamışsa sormaz, çıkmışsa sorar', (WidgetTester t) async {
    final Level lv = makeLevel(25).toLevel();
    await _open(t, lv);
    final int all = lv.arrows.length;
    await t.tap(find.text(_en.gameRestart));
    await _settle(t);
    expect(find.text(_en.gameRestartTitle), findsNothing);

    await _tapArrow(t, lv, bestHint(lv, List<bool>.filled(all, true)));
    expect(_st(t).debugRemaining, all - 1);
    await t.tap(find.text(_en.gameRestart));
    await _settle(t);
    expect(find.text(_en.gameRestartTitle), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('restart-no')));
    await _settle(t);
    expect(_st(t).debugRemaining, all - 1, reason: 'Vazgeç: hiçbir şey değişmez');

    // duraklatma penceresindeki "Baştan Başla" da sorar
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.text(_en.gamePaused), findsOneWidget);
    _btn(t, _en.gameRestart).onTap!();
    await _settle(t);
    expect(find.text(_en.gameRestartTitle), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('restart-yes')));
    await _settle(t);
    expect(_st(t).debugRemaining, all);
    await _end(t);
  });
}
