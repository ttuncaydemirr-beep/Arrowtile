// 1.5.0 Yol Göstergesi (CEO onayı 30 Aralık 2026; docs/48): "önce seç, sonra fırlat" ayarının tamamı 600 jeton, bir kez; önce 3 seviye bedava.
//  - Eski kayıtta ayar açıksa bedava kalır; kapalıysa / yeni oyuncuda satın alınmamıştır
//  - Deneme seviye başına bir kez düşer; bitince ayar YENİ seviye açılırken kapanır ve pencereyle söylenir
//  - Jeton yetmezse hiçbir şey değişmez; ikinci kez ödeme alınmaz
import 'dart:convert';

import 'package:arrowtile/core/economy.dart';
import 'package:arrowtile/core/engine.dart';
import 'package:arrowtile/core/levelgen.dart';
import 'package:arrowtile/core/models.dart';
import 'package:arrowtile/core/save_data.dart';
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

final AppLocalizations _en = lookupAppLocalizations(const Locale('en'));

SaveData _round(SaveData s) => sanitize(jsonDecode(jsonEncode(s.toJson())), 'tr');

Future<AppController> _boot(WidgetTester t, void Function(SaveData) seed, {Widget? home}) async {
  t.view.physicalSize = const Size(412, 2000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    if (d.exceptionAsString().contains('overflowed')) return; // test yazı tipinin kare harfleri
    prev?.call(d);
  };
  addTearDown(() => FlutterError.onError = prev);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0;
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
  app.save
    ..lang = 'en'
    ..unlocked = 60
    ..tips = <String>['curve_tip', 'zoom_tip'];
  seed(app.save);
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      navigatorKey: app.navKey,
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home ?? const Scaffold(body: SizedBox.expand()),
    ),
  ));
  await _settle(t);
  return app;
}

Future<void> _settle(WidgetTester t, [int ms = 600]) async {
  for (int i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 25));
}

Finder get _board => find.byWidgetPredicate((Widget w) => w is CustomPaint && w.painter is BoardPainter);
dynamic _st(WidgetTester t) => t.state(find.byType(GameScreen));

Future<void> _play(WidgetTester t, AppController app, Level lv) async {
  app.navKey.currentState!.push(fadeRoute<void>(GameScreen(level: lv)));
  await _settle(t);
}

Future<void> _tap(WidgetTester t, Level lv, int i) async {
  final List<int> q = lv.arrows[i].cells.first;
  await t.tapAt(t.getTopLeft(_board) + (_st(t).debugBoardPoint(q[0] + 0.5, q[1] + 0.5) as Offset));
  await _settle(t, 1200);
}

void main() {
  tearDown(() => BoardModel.testClock = null);

  group('kayıt', () {
    test('1.5.0 öncesi kayıt: ayar açıksa bedava kalır, kapalıysa satın alınmamış', () {
      expect(sanitize(<String, dynamic>{'aim': true, 'coins': 10}, 'tr').aimPath, isTrue);
      expect(sanitize(<String, dynamic>{'aim': true, 'coins': 10}, 'tr').coins, 10);
      expect(sanitize(<String, dynamic>{'aim': false}, 'tr').aimPath, isFalse);
      expect(sanitize(<String, dynamic>{}, 'tr').aimPath, isFalse);
    });
    test('deneme sırasında kaydedilen oyuncu yeniden açınca sahip SAYILMAZ', () {
      final SaveData s = SaveData.defaults('tr')..aim = true;
      expect(useAimTrial(s, '7'), isTrue);
      final SaveData b = _round(s);
      expect(b.aim, isTrue);
      expect(b.aimPath, isFalse);
      expect(b.aimTrial, <String>['7']);
    });
    test('bozuk deneme listesi onarılır', () {
      final SaveData s = sanitize(<String, dynamic>{
        'aimPath': 'evet',
        'aimTrial': <dynamic>['4', '4', 5, 'x', '2026-12-30', '12345678901', '8', '9'],
      }, 'tr');
      expect(s.aimPath, isFalse);
      expect(s.aimTrial, <String>['4', '2026-12-30', '8']);
      expect(sanitize(<String, dynamic>{'aimTrial': 'x'}, 'tr').aimTrial, isEmpty);
    });
    test('ilerleme, jeton ve temalar eski kayıttan aynen gelir', () {
      final SaveData s = sanitize(<String, dynamic>{
        'coins': 777, 'unlocked': 42, 'stars': <String, int>{'1': 3, '41': 2}, 'themesOwned': <String>['emaye', 'cini'], 'theme': 'cini', 'aim': true,
      }, 'tr');
      expect(<Object>[s.coins, s.unlocked, s.stars.length, s.theme], <Object>[777, 42, 2, 'cini']);
    });
  });

  group('kural', () {
    test('seviye başına bir hak, en çok 3', () {
      final SaveData s = SaveData.defaults('tr')..aim = true;
      expect(useAimTrial(s, '5'), isTrue);
      expect(useAimTrial(s, '5'), isFalse);
      expect(useAimTrial(s, '6'), isTrue);
      expect(aimTrialOver(s, '7'), isFalse);
      expect(useAimTrial(s, '7'), isTrue);
      expect(aimTrialLeft(s), 0);
      expect(aimTrialOver(s, '7'), isFalse, reason: 'son deneme seviyesi yeniden oynanınca da çalışır');
      expect(aimTrialOver(s, '8'), isTrue);
      expect(useAimTrial(s, '8'), isFalse);
    });
    test('satın alma: 600 jeton, bir kez; yetmezse değişmez', () {
      final SaveData s = SaveData.defaults('tr')..coins = 599;
      expect(buyPathGuide(s), isFalse);
      expect(<Object>[s.coins, s.aimPath, s.aim], <Object>[599, false, false]);
      s.coins = 1300;
      expect(buyPathGuide(s), isTrue);
      expect(<Object>[s.coins, s.aimPath, s.aim], <Object>[700, true, true]);
      expect(buyPathGuide(s), isFalse);
      expect(s.coins, 700);
      expect(useAimTrial(s, '9'), isFalse, reason: 'sahip olanın hakkı düşmez');
      expect(_round(s).aimPath, isTrue);
    });
  });

  test('sıfırlama: Yol Göstergesi kalır, deneme hakkı yenilenmez, ilerleme sıfırlanır', () {
    final SaveData own = resetProgress(SaveData.defaults('tr')
      ..coins = 900
      ..unlocked = 30
      ..aimPath = true
      ..aim = true);
    expect(<Object>[own.aimPath, own.aim, own.coins, own.unlocked], <Object>[true, true, 50, 1]);
    final SaveData trial = resetProgress(SaveData.defaults('tr')..aimTrial = <String>['1', '2', '3']);
    expect(trial.aimPath, isFalse);
    expect(aimTrialLeft(trial), 0);
  });

  testWidgets('deneme bitince jeton yetmezse: eksik miktar söylenir, jeton gitmez', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) {
      s
        ..aim = true
        ..coins = 250
        ..aimTrial = <String>['22', '23', '24'];
    });
    await _play(t, app, makeLevel(25).toLevel());
    await t.tap(find.text(_en.shopBuy));
    await _settle(t, 300);
    expect(app.toastText, _en.pathNeed(350));
    expect(<Object>[app.save.coins, app.save.aimPath, app.save.aim], <Object>[250, false, false]);
    await _end(t);
  });

  testWidgets('deneme: ilk dokunuş hak düşürür ve oku oynatmaz, ikinci dokunuş fırlatır', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) => s.aim = true);
    final Level lv = makeLevel(25).toLevel();
    await _play(t, app, lv);
    final int n = lv.arrows.length;
    final int a = bestHint(lv, List<bool>.filled(n, true));
    await _tap(t, lv, a);
    expect(_st(t).debugRemaining, n);
    expect(app.save.aimTrial, <String>['25']);
    await _tap(t, lv, a);
    expect(_st(t).debugRemaining, n - 1);
    expect(app.save.aimTrial, <String>['25'], reason: 'aynı seviyede ikinci hak gitmez');
    expect(app.save.coins, 50);
    await _end(t);
  });

  testWidgets('deneme bitince: yeni seviyede ayar kapanır, pencere çıkar; Satın al çalışır', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) {
      s
        ..aim = true
        ..coins = 650
        ..aimTrial = <String>['22', '23', '24'];
    });
    await _play(t, app, makeLevel(25).toLevel());
    expect(app.save.aim, isFalse);
    expect(find.text(_en.pathTrialEnd(600)), findsOneWidget);
    await t.tap(find.text(_en.shopBuy));
    await _settle(t);
    expect(<Object>[app.save.coins, app.save.aimPath, app.save.aim], <Object>[50, true, true]);
    await _end(t);
  });

  testWidgets('deneme bitince Vazgeç: tek dokunuş fırlatır, pencere yeniden çıkmaz', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) {
      s
        ..aim = true
        ..aimTrial = <String>['22', '23', '24'];
    });
    final Level lv = makeLevel(25).toLevel();
    await _play(t, app, lv);
    await t.tap(find.text(_en.commonCancel));
    await _settle(t);
    final int n = lv.arrows.length;
    await _tap(t, lv, bestHint(lv, List<bool>.filled(n, true)));
    expect(_st(t).debugRemaining, n - 1);
    app.navKey.currentState!.pop();
    await _settle(t);
    await _play(t, app, makeLevel(26).toLevel());
    expect(find.text(_en.pathTrialEnd(600)), findsNothing);
    await _end(t);
  });

  testWidgets('son deneme seviyesi yeniden açılınca pencere çıkmaz, gösterge çalışır', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) {
      s
        ..aim = true
        ..aimTrial = <String>['23', '24', '25'];
    });
    await _play(t, app, makeLevel(25).toLevel());
    expect(app.save.aim, isTrue);
    expect(find.text(_en.pathTrialEnd(600)), findsNothing);
    await _end(t);
  });

  testWidgets('mağaza: fiyat ve kalan deneme yazar; onayla alınır, sonra düğme kalkar', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) => s.coins = 600, home: const ShopScreen());
    await t.tap(find.text(_en.shopBoosters));
    await _settle(t);
    expect(find.text(_en.pathName), findsOneWidget);
    expect(find.textContaining(_en.pathTrialLeft(3)), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('shop-path')));
    await _settle(t);
    expect(find.text(_en.pathConfirm(600)), findsOneWidget);
    expect(app.save.coins, 600, reason: 'onaysız jeton gitmez');
    await t.tap(find.text(_en.shopBuy).last);
    await _settle(t);
    expect(<Object>[app.save.coins, app.save.aimPath], <Object>[0, true]);
    expect(find.byKey(const ValueKey<String>('shop-path')), findsNothing);
    expect(find.text(_en.shopOwned), findsOneWidget);
    await _end(t);
  });

  testWidgets('mağaza: jeton yetmezse eksik miktarı söyler, onay sormaz', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) => s.coins = 250, home: const ShopScreen());
    await t.tap(find.text(_en.shopBoosters));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey<String>('shop-path')));
    await _settle(t, 300);
    expect(find.text(_en.pathConfirm(600)), findsNothing);
    expect(<Object>[app.save.coins, app.save.aimPath], <Object>[250, false]);
    await _end(t);
  });

  testWidgets('ayarlar: hak varken açılır; hak bitince açmak satın almaya götürür; sahipte serbest', (WidgetTester t) async {
    final AppController app = await _boot(t, (SaveData s) => s.coins = 600, home: const SettingsScreen());
    final Finder sw = find.byKey(const ValueKey<String>('sw-aim'));
    await t.tap(sw);
    await _settle(t);
    expect(app.save.aim, isTrue);
    await t.tap(sw);
    await _settle(t);
    expect(app.save.aim, isFalse);
    app.save.aimTrial = <String>['1', '2', '3'];
    await t.tap(sw);
    await _settle(t);
    expect(app.save.aim, isFalse);
    expect(find.text(_en.pathConfirm(600)), findsOneWidget);
    await t.tap(find.text(_en.shopBuy).last);
    await _settle(t);
    expect(<Object>[app.save.coins, app.save.aimPath, app.save.aim], <Object>[0, true, true]);
    expect(find.byKey(const ValueKey<String>('set-path')), findsNothing);
    await t.tap(sw);
    await _settle(t);
    expect(app.save.aim, isFalse);
    await _end(t);
  });
}
