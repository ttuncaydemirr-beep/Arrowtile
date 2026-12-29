// 1.4.4 (docs/45): mağaza öğeleri ne işe yaradığını söyler; satın alma onayı neyin alındığını, uyarı eksik jetonu yazar.
// Ayrıca: gizlilik seçenekleri değişince önceden yüklenmiş reklamın atılması kaynak düzeyinde denetlenir (SDK çağrıları cihazda denenir).
import 'dart:io';

import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

Future<AppController> _boot(WidgetTester t, Widget home) async {
  t.view.physicalSize = const Size(412, 2400);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    prev?.call(d);
  };
  addTearDown(() => FlutterError.onError = prev);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
  app.save.lang = 'en';
  app.save.unlocked = 4;
  app.save.stars[1] = 3;
  app.save.stars[2] = 1;
  app.save.stars[3] = 2;
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  ));
  await t.pump(const Duration(milliseconds: 300));
  return app;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  final AppLocalizations en = lookupAppLocalizations(const Locale('en'));

  testWidgets('temalar: açıklamalar görünür; "tek renk" uyarısı yalnız o ayarda', (WidgetTester t) async {
    final AppController app = await _boot(t, const ShopScreen());
    expect(find.text(en.shopThemesDesc), findsOneWidget);
    for (final String d in <String>[en.themeEmayeDesc, en.themeLokumDesc, en.themeCiniDesc, en.themeBakirDesc, en.themeGeceDesc]) {
      expect(find.text(d), findsOneWidget, reason: d);
    }
    expect(find.text(en.adsRemoveKeeps), findsOneWidget);
    final Finder warn = find.text(en.shopThemesMono(en.settingsAcMono));
    expect(warn, findsNothing);
    app.save.arrowColor = 'mono';
    app.commit();
    await t.pump();
    expect(warn, findsOneWidget);
    await _end(t);
  });

  testWidgets('satın alma: jeton yetmezse eksik miktar; yeterse onayda tema adı, jeton bir kez düşer', (WidgetTester t) async {
    final AppController app = await _boot(t, const ShopScreen());
    app.save.coins = 299;
    app.commit();
    await t.pump();
    await t.tap(find.text(en.shopBuy).first); // Lokum, 300
    await t.pump(const Duration(milliseconds: 300));
    expect(app.save.coins, 299);
    expect(app.save.themesOwned, isNot(contains('lokum')));

    app.save.coins = 300;
    app.commit();
    await t.pump();
    await t.tap(find.text(en.shopBuy).first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(en.shopConfirmTheme(en.themeLokum, 300)), findsOneWidget);
    await t.tap(find.text(en.shopBuy).last); // penceredeki düğme
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(app.save.coins, 0);
    expect(app.save.themesOwned, contains('lokum'));
    expect(app.save.theme, 'lokum');
    await _end(t);
  });

  testWidgets('yardımcılar: ipucu fiyatı "oyunda kullanım" olarak yazar, ücretsiz hak açıklamada', (WidgetTester t) async {
    final AppController app = await _boot(t, const ShopScreen());
    app.save.freeHints = 2;
    app.commit();
    await t.tap(find.text(en.shopBoosters));
    await t.pump();
    expect(find.text(en.shopBoostersDesc), findsOneWidget);
    expect(find.text(en.shopHintUse(50)), findsOneWidget);
    expect(find.textContaining(en.shopHintOwned(2)), findsOneWidget);
    expect(find.text(en.shopCoinsTitle), findsOneWidget);
    await _end(t);
  });

  test('gizlilik seçenekleri: form kapanınca izin okunur, eski reklam atılır, sonra yeniden yüklenir; form açılamazsa atılmaz', () {
    final String src = File('lib/services/ads_service.dart').readAsStringSync();
    final String body = src.substring(src.indexOf('Future<void> showPrivacyOptions()'), src.indexOf('void _dropPreloaded()'));
    final int form = body.indexOf('await c.future'), drop = body.indexOf('_dropPreloaded()'), upd = body.indexOf('await _afterConsentUpdate()'), load = body.indexOf('_loadInterstitial()');
    expect(form, greaterThan(0));
    expect(upd, greaterThan(form));
    expect(body.indexOf('if (!shown) return'), greaterThan(upd));
    expect(drop, greaterThan(body.indexOf('if (!shown) return')));
    expect(load, greaterThan(drop));
    expect(RegExp(r'epoch != _consentEpoch').allMatches(src).length, 2); // yoldaki geçiş + ödüllü yükleme de kullanılmaz
  });
}
