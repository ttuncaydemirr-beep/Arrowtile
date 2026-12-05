// 1.3.0 çıkış düzenlemesi (sahip kararı 29 Kasım 2026):
//  - ana menüde geri hareketi uygulamayı hemen kapatmaz, "Oyundan çıkılsın mı?" penceresi açar (+ günlük bulmaca hatırlatması);
//  - Ayarlar'ın en altında "Oyundan çık" satırı aynı pencereyi açar;
//  - onaylanınca kayıt diske yazılır (beklenir), SONRA uygulama kapanır; çıkışta reklam gösterilmez (hiçbir reklam çağrısı yok);
//  - pencere 4 dilde dar ekranda büyük yazıyla taşmaz.
import 'dart:convert';

import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

class _Ctx {
  final AppController app;
  final FakePlatform ads;
  final List<String> events;
  _Ctx(this.app, this.ads, this.events);
}

Future<_Ctx> _pump(WidgetTester t, String lang, Widget home, {Size size = const Size(412, 915), double scale = 1.0}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final FakePlatform ads = FakePlatform();
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: ads)))!;
  app.save.lang = lang;
  final List<String> events = <String>[];
  app.systemExit = () async {
    // çıkış anında kayıt diskte olmalı
    final SharedPreferences p = await SharedPreferences.getInstance();
    final String? raw = p.getString(SaveStore.key);
    events.add('exit coins=${raw == null ? 'yok' : (jsonDecode(raw) as Map<String, dynamic>)['coins']}');
  };
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      locale: Locale(lang),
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
  return _Ctx(app, ads, events);
}

Future<void> _back(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pump();
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> _done(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

const List<String> _adCalls = <String>['interstitial', 'blocked', 'rewarded', 'blockedR'];

void main() {
  testWidgets('ana menüde geri: pencere açılır, Vazgeç ile kapanır, uygulama kapanmaz', (WidgetTester t) async {
    final _Ctx c = await _pump(t, 'tr', const MenuScreen());
    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));
    await _back(t);
    expect(find.text(tr.exitTitle), findsOneWidget);
    expect(find.text(tr.exitDailyToday), findsOneWidget, reason: 'bugünkü bulmaca çözülmedi → bugünün hatırlatması');
    // pencere açıkken ikinci geri: pencere kapanır (üst üste ikinci pencere yok)
    await _back(t);
    expect(find.text(tr.exitTitle), findsNothing);
    expect(find.byType(MenuScreen), findsOneWidget);
    await _back(t);
    expect(find.text(tr.exitTitle), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('exit-cancel')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text(tr.exitTitle), findsNothing);
    expect(c.events, isEmpty);
    await _done(t);
  });

  testWidgets('ana menüde geri → Çık: önce kayıt diske yazılır, sonra kapanır; reklam çağrısı yok', (WidgetTester t) async {
    final _Ctx c = await _pump(t, 'tr', const MenuScreen());
    c.app.save.coins = 4321; // diske yazılmamış değişiklik
    final int before = c.ads.calls.length;
    await _back(t);
    await t.tap(find.byKey(const ValueKey<String>('exit-yes')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 300));
    expect(c.events, <String>['exit coins=4321']);
    expect(c.ads.calls.skip(before).where((String s) => _adCalls.any(s.startsWith)), isEmpty, reason: 'çıkışta reklam yok');
    await _done(t);
  });

  testWidgets('Ayarlar en altta "Oyundan çık": pencere → Çık → kapanır', (WidgetTester t) async {
    final _Ctx c = await _pump(t, 'en', const SettingsScreen());
    final AppLocalizations en = lookupAppLocalizations(const Locale('en'));
    final Finder row = find.byKey(const ValueKey<String>('settings-exit'));
    await t.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(row); // 1.3.0: dil seçici 4 satır → sayfa uzadı; satırı tam görünür yap
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text(en.settingsExit), findsOneWidget);
    // "İlerlemeyi sıfırla"dan sonra (en altta)
    expect(t.getTopLeft(row).dy, greaterThan(t.getTopLeft(find.text(en.settingsReset)).dy));
    await t.tap(row);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text(en.exitTitle), findsOneWidget);
    await t.tap(find.byKey(const ValueKey<String>('exit-yes')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump(const Duration(milliseconds: 300));
    expect(c.events.length, 1);
    await _done(t);
  });

  testWidgets('bugünkü bulmaca çözüldüyse yarının hatırlatması', (WidgetTester t) async {
    final _Ctx c = await _pump(t, 'de', const MenuScreen());
    c.app.save.dp.done[c.app.today()] = 1;
    final AppLocalizations de = lookupAppLocalizations(const Locale('de'));
    await _back(t);
    expect(find.text(de.exitDailyTomorrow), findsOneWidget);
    await _done(t);
  });

  for (final String lang in kLangs /* 1.3.0: 8 dil */) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
      testWidgets('çıkış penceresi $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3×: taşma yok', (WidgetTester t) async {
        final List<String> overflow = <String>[];
        final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails d) {
          if (d.exceptionAsString().contains('overflowed')) {
            overflow.add(d.exceptionAsString());
            return;
          }
          prev?.call(d);
        };
        addTearDown(() => FlutterError.onError = prev);
        await _pump(t, lang, const MenuScreen(), size: sz, scale: 1.3);
        overflow.clear(); // menünün kendisi bu testin konusu değil
        await _back(t);
        final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
        expect(find.text(loc.exitTitle), findsOneWidget);
        expect(find.text(loc.exitYes), findsOneWidget);
        expect(overflow, isEmpty, reason: overflow.join('\n'));
        await _done(t);
      });
    }
  }
}
