// 1.4.0 (CEO kararı 7 Aralık 2026): Sıralama ekranına banner — menü/harita kurallarıyla aynı.
//  - En altta sabit 56 dp yer + üstünde 16 dp boşluk; 320×568 ve 360×640, yazı 1,0 ve 1,3, 8 dil: düğmeler yuvaya 16 dp'den yakın değil, taşma yok.
//  - Ekranda tek reklam: Sıralama menünün üstüne açılınca menünün reklamı bırakılır.
//  - "Reklamları kaldır" alınmışsa banner da ayrılan yer de yok; banner_leaderboard_enabled=false ise yok; kontrol grubunda yok.
//  - Onay formu yanıtlanmadan (SDK hazır değil) reklam istenmez; Analytics placement = leaderboard; Tanılama satırı.
import 'package:arrowtile/core/ads_rules.dart';
import 'package:arrowtile/core/banner_policy.dart';
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/play_games_service.dart' show LbRow, LbMine;
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/ad_banner.dart';
import 'package:arrowtile/ui/screens/diag_screen.dart' show diagReport;
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/widgets.dart' show Pressable;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';
import 'fake_telemetry.dart';

const Key _strip = ValueKey<String>('ad-banner-strip');
const Key _ad = ValueKey<String>('ad-banner');

FakePlayGames _pg({bool joined = true}) => FakePlayGames()
  ..authenticated = joined
  ..myRank = const LbMine(123456, 4999999)
  ..rows = <LbRow>[for (int i = 1; i <= 20; i++) LbRow(i, 'Çok uzun bir oyuncu adı numara $i', 199999999 - i)];

Future<AppController> _boot(
  WidgetTester t, {
  String lang = 'en',
  Size size = const Size(360, 640),
  double scale = 1.0,
  FakePlatform? fp,
  FakeTelemetry? tel,
  RemoteFlags? remote,
  int? bucket,
  FakePlayGames? pg,
  bool join = true,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final AppController app = (await t.runAsync(
    () => AppController.create(
      adsPlatform: fp ?? FakePlatform(),
      telemetry: tel,
      remote: remote,
      bannerBucket: bucket,
      playGames: pg ?? _pg(joined: join),
    ),
  ))!;
  app.save.lang = lang;
  if (join) await t.runAsync(() => app.lb.join());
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
  await t.pump();
  app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
  await t.pump();
  await t.pump(const Duration(milliseconds: 500));
  return app;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

/// Görünen dokunulabilir öğeler (kaydırılan listede görünüm alanıyla kırpılmış).
List<Rect> _visibleTappables(WidgetTester t) {
  final Rect screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  final List<Rect> out = <Rect>[];
  for (final Element e in find.byType(Pressable).evaluate()) {
    final RenderBox? box = e.renderObject as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) continue;
    Rect r = box.localToGlobal(Offset.zero) & box.size;
    final Finder scroll = find.ancestor(of: find.byElementPredicate((Element x) => identical(x, e)), matching: find.byType(Scrollable));
    if (scroll.evaluate().isNotEmpty) r = r.intersect(t.getRect(scroll.first));
    r = r.intersect(screen);
    if (r.width <= 0 || r.height <= 0) continue;
    out.add(r);
  }
  return out;
}

void _expectGap(WidgetTester t, String what) {
  expect(find.byKey(_strip), findsOneWidget, reason: '$what: banner yuvası ayrılmış olmalı');
  final Rect strip = t.getRect(find.byKey(_strip));
  expect(strip.height, kBannerSlotHeight, reason: '$what: sabit 56 dp');
  final List<Rect> taps = _visibleTappables(t);
  expect(taps, isNotEmpty, reason: what);
  for (final Rect r in taps) {
    expect(strip.top - r.bottom, greaterThanOrEqualTo(kBannerGap), reason: '$what: $r banner yuvasına (${strip.top}) çok yakın');
  }
  // liste (kaydırılan içerik) yuvanın 16 dp üstünde biter
  expect(strip.top - t.getRect(find.byKey(const ValueKey<String>('lb-list'))).bottom, greaterThanOrEqualTo(kBannerGap), reason: what);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    AdBannerSlot.debugLoader = null;
    AdBannerSlot.retryAfter = const Duration(seconds: 60);
  });

  void neverLoads() => AdBannerSlot.debugLoader = (int w, {required onLoaded, required onFailed, onImpression}) {};

  for (final Size size in <Size>[const Size(320, 568), const Size(360, 640)]) {
    for (final double scale in <double>[1.0, 1.3]) {
      for (final String lang in kLangs) {
        testWidgets('Sıralama ${size.width.toInt()}×${size.height.toInt()} $lang yazı ×$scale: yuva altta, düğmeler ≥16 dp uzakta, taşma yok', (
          WidgetTester t,
        ) async {
          neverLoads();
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
          // katılmamış (Katıl kartı) ve katılmış (tablo) hâller
          for (final bool join in <bool>[false, true]) {
            await _boot(t, lang: lang, size: size, scale: scale, join: join);
            _expectGap(t, 'lb/$join/$lang/$scale/${size.width}');
            for (int i = 0; i < 8; i++) {
              await t.drag(find.byKey(const ValueKey<String>('lb-list')), const Offset(0, -400), warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 100));
            }
            _expectGap(t, 'lb-sonu/$join/$lang/$scale/${size.width}');
            await _end(t);
          }
          FlutterError.onError = prev;
          expect(overflow, isEmpty, reason: overflow.join('\n'));
        });
      }
    }
  }

  testWidgets('ekranda tek reklam: Sıralama menünün üstüne açılınca menünün reklamı bırakılır; placement = leaderboard', (WidgetTester t) async {
    int live = 0;
    final List<String> loaded = <String>[];
    AdBannerSlot.debugLoader = (int w, {required onLoaded, required onFailed, onImpression}) {
      live++;
      onLoaded(BannerHandle(const ColoredBox(color: Colors.red), const Size(320, 50), () => live--));
    };
    final FakeTelemetry tel = FakeTelemetry();
    await _boot(t, tel: tel);
    await t.pump();
    await t.pump();
    expect(find.byKey(_ad), findsOneWidget, reason: 'yalnızca üstteki ekranın reklamı görünür');
    expect(find.byKey(_ad, skipOffstage: false), findsOneWidget, reason: 'alttaki menüde reklam görünümü kalmaz');
    expect(live, 1, reason: 'aynı anda tek yüklü banner');
    for (final LoggedEvent e in tel.named('banner_loaded')) {
      loaded.add(e.params['placement']! as String);
    }
    expect(loaded.last, 'leaderboard');
    expect(tel.named('banner').any((LoggedEvent e) => e.params['screen'] == 'leaderboard'), isTrue);
    // geri dönünce Sıralama'nın reklamı bırakılır
    app0(t).navKey.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    expect(live, lessThanOrEqualTo(1));
    await _end(t);
    expect(live, 0);
  });

  testWidgets('"Reklamları kaldır" alınmışsa Sıralama\'da banner yok, yer de ayrılmaz, istek atılmaz', (WidgetTester t) async {
    int calls = 0;
    AdBannerSlot.debugLoader = (int w, {required onLoaded, required onFailed, onImpression}) => calls++;
    await _boot(t, fp: FakePlatform()..owns = true);
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byKey(_strip), findsNothing);
    expect(find.byKey(_ad), findsNothing);
    expect(calls, 0);
    await _end(t);
  });

  testWidgets('banner_leaderboard_enabled = false: Sıralama\'da banner ve yer yok; menüde var', (WidgetTester t) async {
    neverLoads();
    const RemoteFlags rf = StaticRemoteFlags(<String, Object>{kRcBannerLeaderboard: false, kRcBannerHoldoutPct: 0});
    final AppController app = await _boot(t, remote: rf, bucket: 0);
    expect(find.byKey(_strip), findsNothing);
    expect(app.mon.bannerVisible(AdScreen.leaderboard), isFalse);
    expect(app.mon.bannerVisible(AdScreen.menu), isTrue);
    expect(diagReport(app), contains('banner_leaderboard: false'));
    app.navKey.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(_strip), findsOneWidget, reason: 'menü banner\'ı etkilenmez');
    await _end(t);
  });

  testWidgets('kontrol grubunda (aynı kova) Sıralama\'da banner yok; Tanılama satırı varsayılanla true', (WidgetTester t) async {
    int calls = 0;
    AdBannerSlot.debugLoader = (int w, {required onLoaded, required onFailed, onImpression}) => calls++;
    // 1.4.0: varsayılan kontrol grubu %0; kontrol grubu Remote Config ile açılır (kova 10 < %50)
    final AppController app = await _boot(t, bucket: 10, remote: const StaticRemoteFlags(<String, Object>{kRcBannerHoldoutPct: 50}));
    expect(app.bannerPolicy.holdout, isTrue);
    expect(find.byKey(_strip), findsNothing);
    expect(calls, 0);
    expect(diagReport(app), contains('banner_leaderboard: true'));
    await _end(t);
  });

  testWidgets('onay formu yanıtlanmadan (SDK hazır değil) reklam istenmez; yer önceden ayrılır', (WidgetTester t) async {
    int calls = 0;
    AdBannerSlot.debugLoader = (int w, {required onLoaded, required onFailed, onImpression}) => calls++;
    await _boot(t, fp: FakePlatform()..sdk = false);
    await t.pump(const Duration(milliseconds: 300));
    expect(calls, 0);
    expect(find.byKey(_strip), findsOneWidget);
    expect(find.byKey(_ad), findsNothing);
    await _end(t);
  });
}

AppController app0(WidgetTester t) => AppScope.read(t.element(find.byType(MenuScreen, skipOffstage: false)));
