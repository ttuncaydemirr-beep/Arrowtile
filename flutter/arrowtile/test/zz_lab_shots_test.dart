// YALNIZCA inceleme (sohbet/test-laboratuvari): gerçek 1.4.5 ekranlarının görüntüsü. Ana dala alınmaz.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:arrowtile/app.dart';
import 'package:arrowtile/config/ads_config.dart';
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/invite.dart';
import 'package:arrowtile/ui/screens/daily_dialogs.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
import 'package:arrowtile/ui/screens/map_screen.dart';
import 'package:arrowtile/ui/screens/privacy_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final GlobalKey _root = GlobalKey();
bool _fonts = false;

Future<void> _load() async {
  if (_fonts) return;
  _fonts = true;
  Future<void> f(String fam, List<String> files) async {
    final FontLoader l = FontLoader(fam);
    for (final String x in files) {
      l.addFont(Future<ByteData>.value(ByteData.sublistView(File(x).readAsBytesSync())));
    }
    await l.load();
  }

  const List<String> w = <String>['Regular', 'Medium', 'SemiBold', 'Bold'];
  await f(kAppFont, <String>[for (final String x in w) 'assets/fonts/ReadexPro-$x.ttf']);
  await f('OnestCyrillic', <String>[for (final String x in w) 'assets/fonts/OnestCyrillic-$x.ttf']);
  final String root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final File mi = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (mi.existsSync()) await f('MaterialIcons', <String>[mi.path]);
}

void main() {
  const List<(String, String, Size, double, String)> variants = <(String, String, Size, double, String)>[
    ('tr-acik', 'tr', Size(412, 915), 1.0, 'light'),
    ('tr-koyu', 'tr', Size(412, 915), 1.0, 'dark'),
    ('en-acik', 'en', Size(412, 915), 1.0, 'light'),
    ('ar-koyu', 'ar', Size(412, 915), 1.0, 'dark'),
    ('de-kucuk', 'de', Size(320, 568), 1.3, 'light'),
    ('ru-kucuk', 'ru', Size(360, 640), 1.0, 'light'),
    ('tr-tablet', 'tr', Size(800, 1100), 1.0, 'light'),
  ];
  tearDown(() {
    AdsConfig.autoPlayTestOverride = false;
    BoardModel.testClock = null;
  });
  for (final (String name, String lang, Size size, double scale, String look) in variants) {
    testWidgets('gorsel $name', (WidgetTester t) async {
      await t.runAsync(_load);
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0;
      final List<String> errs = <String>[];
      final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails d) => errs.add(d.exceptionAsString().split('\n').first);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlayGames pg = FakePlayGames()
        ..authenticated = true
        ..myRank = const LbMine(0, 5400)
        ..rows = <LbRow>[for (int i = 1; i <= 20; i++) LbRow(i, 'Oyuncu $i', 60000 - i * 2300, 'p$i')];
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = lang;
      app.save.appearance = look;
      await t.pumpWidget(RepaintBoundary(key: _root, child: ArrowtileApp(controller: app)));
      await t.pump(const Duration(seconds: 1));
      int n = 0;
      final Directory out = Directory('build/lab/$name')..createSync(recursive: true);
      Future<void> shot(String s) async {
        n++;
        await t.runAsync(() async {
          final ui.Image im = await (_root.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
          final ByteData? b = await im.toByteData(format: ui.ImageByteFormat.png);
          File('${out.path}/${n.toString().padLeft(2, '0')}-$s.png').writeAsBytesSync(b!.buffer.asUint8List());
        });
      }

      final NavigatorState nav = app.navKey.currentState!;
      Future<void> settle([int ms = 900]) async {
        for (int i = 0; i < ms ~/ 100; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
      }

      Future<void> page(Widget w, String s, {int ms = 900}) async {
        nav.push(fadeRoute<void>(w));
        await settle(ms);
        await shot(s);
      }

      Future<void> home() async {
        nav.popUntil((Route<dynamic> r) => r.isFirst);
        await settle(600);
      }

      Future<void> down(Finder f, double dy) async {
        if (f.evaluate().isEmpty) return;
        await t.drag(f.first, Offset(0, -dy), warnIfMissed: false);
        await settle(700);
      }

      await shot('ilk-acilis-menu');
      await page(const MapScreen(), 'ilk-harita');
      await home();
      await page(GameScreen(level: app.getLevel(1)!), 'seviye1-ogretici', ms: 1500);
      await home();
      app.save
        ..unlocked = 97
        ..coins = 480
        ..freeHints = 1;
      app.save.tutorialDone.addAll(<int>[1, 2, 3]);
      for (int i = 1; i <= 96; i++) {
        app.save.stars[i] = 3 - (i % 4 == 3 ? 1 : 0);
      }
      app.commit();
      app.lb.onBackupImported();
      await settle();
      await shot('menu-ilerlemis');
      await page(const MapScreen(), 'harita');
      await home();
      for (final int id in <int>[13, 47, 96]) {
        await page(GameScreen(level: app.getLevel(id)!), 'seviye$id', ms: 1500);
        await home();
      }
      await page(const ShopScreen(), 'magaza');
      await down(find.byType(Scrollable), 600);
      await shot('magaza-alt');
      await home();
      await page(const SettingsScreen(), 'ayarlar');
      for (int i = 0; i < 3; i++) {
        await down(find.byType(Scrollable), size.height * .7);
        await shot('ayarlar-${i + 2}');
      }
      await home();
      await page(const LeaderboardScreen(), 'siralama-katil');
      await t.runAsync(() => app.lb.join());
      await settle();
      if (find.byKey(const ValueKey<String>('lbs-all')).evaluate().isNotEmpty) {
        await t.tap(find.byKey(const ValueKey<String>('lbs-all')), warnIfMissed: false);
        await settle();
      }
      await shot('siralama');
      await home();
      openDailyReward(app.navKey.currentContext!);
      await settle();
      await shot('gunluk-odul');
      await home();
      openInvite(app.navKey.currentContext!);
      await settle();
      await shot('davet');
      await home();
      await page(const PrivacyScreen(), 'gizlilik');
      await home();
      // seviye sonu: kendi kendine çözer
      AdsConfig.autoPlayTestOverride = true;
      nav.push(fadeRoute<void>(GameScreen(level: app.getLevel(12)!)));
      for (int i = 0; i < 900; i++) {
        await t.pump(const Duration(milliseconds: 100));
        if (find.byWidgetPredicate((Widget w) => w.runtimeType.toString().contains('EndSheet') || w.runtimeType.toString().contains('EndBody')).evaluate().isNotEmpty ||
            find.textContaining(RegExp('Seviye Tamam|Level Complete|geschafft|пройден|اكتمل')).evaluate().isNotEmpty) {
          break;
        }
      }
      await settle(700);
      await shot('seviye-sonu');
      AdsConfig.autoPlayTestOverride = false;
      File('${out.path}/hatalar.txt').writeAsStringSync(errs.join('\n'));
      // ignore: avoid_print
      print('LAB $name goruntu=$n hata=${errs.length} ${errs.toSet().take(6).join(' | ')}');
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 10));
      FlutterError.onError = prev;
    }, timeout: const Timeout(Duration(minutes: 8)));
  }
}
