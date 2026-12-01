// 1.3.0 (4) diller: es, pt, ru, id eklendi (Sohbet çevirileri).
//  - dil seçici 8 dil, 4 satır × 2; her dil kendi adıyla (endonim); dokununca dil değişir
//  - mevcut oyuncunun kayıtlı dili ve kayıt biçimi değişmez (cihaz dili sonradan değişse de)
//  - yeni kurulumda cihaz dili: ru/es/pt/id seçilir; eski Android'in Endonezce kodu "in" → id; desteklenmeyen dil → en
//  - Rusça için Kiril yedek yazı tipi (Onest, yalnız Kiril alt kümesi) temada tanımlı ve paket dosyaları yerinde
//  - GERÇEK yazı tipleriyle (Readex Pro + Onest; test yazı tipi Ahem değil) dar ekranda büyük yazıda taşma yok:
//    menü, ayarlar, mağaza (harita başlığı: visual_fixes_test) — 8 dil × 320x568 / 360x640 × yazı 1.3
import 'dart:convert';
import 'dart:io';

import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/l10n/l10n_lookup.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

bool _fontsLoaded = false;
Future<void> _loadRealFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  Future<void> load(String family, List<String> files) async {
    final FontLoader l = FontLoader(family);
    for (final String f in files) {
      l.addFont(Future<ByteData>.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
    }
    await l.load();
  }

  await load(kAppFont, <String>['ReadexPro-Regular.ttf', 'ReadexPro-Medium.ttf', 'ReadexPro-SemiBold.ttf', 'ReadexPro-Bold.ttf']);
  await load('OnestCyrillic',
      <String>['OnestCyrillic-Regular.ttf', 'OnestCyrillic-Medium.ttf', 'OnestCyrillic-SemiBold.ttf', 'OnestCyrillic-Bold.ttf']);
}

ThemeData _theme() => ThemeData(fontFamily: kAppFont, fontFamilyFallback: kAppFontFallback);

Future<AppController> _boot(WidgetTester t, String lang, Widget home,
    {Size size = const Size(412, 915), double scale = 1.0, Map<String, Object>? prefs}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0; // animasyon saati test saatine bağlı
  addTearDown(() => BoardModel.testClock = null);
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
  app.save.lang = lang;
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      navigatorKey: app.navKey,
      theme: _theme(),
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
  await t.pump(const Duration(milliseconds: 400));
  return app;
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  test('8 dil: sıra tr, en, de, ar, es, pt, ru, id; endonimler her dilde aynı', () {
    expect(kLangs, <String>['tr', 'en', 'de', 'ar', 'es', 'pt', 'ru', 'id']);
    const Map<String, String> endo = <String, String>{
      'tr': 'Türkçe', 'en': 'English', 'de': 'Deutsch', 'ar': 'العربية',
      'es': 'Español', 'pt': 'Português', 'ru': 'Русский', 'id': 'Bahasa Indonesia',
    };
    for (final String ui in kLangs) {
      final AppLocalizations loc = lookupAppLocalizations(Locale(ui));
      for (final String l in kLangs) {
        expect(langEndonym(loc, l), endo[l], reason: '$ui arayüzünde $l');
      }
    }
    expect(AppLocalizations.supportedLocales.map((Locale l) => l.languageCode).toSet(), kLangs.toSet());
  });

  testWidgets('dil seçici: 8 düğme, 4 satır × 2; Русский\'ye dokununca dil ru olur ve kaydedilir', (WidgetTester t) async {
    final AppController app = await _boot(t, 'tr', const SettingsScreen());
    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));
    final List<Rect> rects = <Rect>[];
    for (final String l in kLangs) {
      final Finder f = find.text(langEndonym(tr, l));
      await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
      rects.add(t.getRect(f));
    }
    // 4 satır: her çiftin üst kenarı aynı satırda, satırlar aşağı doğru
    final Set<int> rows = rects.map((Rect r) => (r.center.dy / 10).round()).toSet();
    expect(rows.length, 4, reason: rects.toString());
    await t.ensureVisible(find.text('Русский'));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Русский'));
    await t.pump(const Duration(milliseconds: 300));
    expect(app.save.lang, 'ru');
    final SharedPreferences p = (await t.runAsync(SharedPreferences.getInstance))!;
    expect((jsonDecode(p.getString(SaveStore.key)!) as Map<String, dynamic>)['lang'], 'ru');
    await _end(t);
  });

  testWidgets('mevcut oyuncu: kayıtlı dil (tr) cihaz dili ru olsa da korunur; kayıt alanları aynı', (WidgetTester t) async {
    t.platformDispatcher.localeTestValue = const Locale('ru');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    final Map<String, dynamic> old = <String, dynamic>{'v': 1, 'lang': 'tr', 'unlocked': 37, 'coins': 420};
    SharedPreferences.setMockInitialValues(<String, Object>{SaveStore.key: jsonEncode(old), SaveStore.langKey: 'tr'});
    final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
    expect(app.save.lang, 'tr');
    expect(app.save.unlocked, 37);
    expect(app.save.coins, 420);
    final Map<String, dynamic> j = app.save.toJson();
    expect(j['lang'], 'tr');
    expect(j.containsKey('lang'), isTrue, reason: 'kayıt biçimi: dil yine "lang" alanında, dil kodu olarak');
  });

  test('yeni kurulum: cihaz dil kodu → oyun dili (in → id, desteklenmeyen → en)', () {
    const Map<String, String> cases = <String, String>{
      'ru': 'ru', 'es': 'es', 'pt': 'pt', 'id': 'id', 'in': 'id', 'tr': 'tr', 'ar': 'ar', 'fr': 'en', 'zh': 'en',
    };
    cases.forEach((String code, String want) => expect(AppController.langForDeviceCode(code), want, reason: code));
  });

  test('Kiril yedek yazı tipi: temada tanımlı, pubspec\'te 4 kalınlık, dosyalar ve OFL lisansı yerinde', () {
    expect(kAppFontFallback, contains('OnestCyrillic'));
    final String pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('family: OnestCyrillic'));
    for (final String w in <String>['Regular', 'Medium', 'SemiBold', 'Bold']) {
      expect(pub, contains('assets/fonts/OnestCyrillic-$w.ttf'));
      expect(File('assets/fonts/OnestCyrillic-$w.ttf').lengthSync(), greaterThan(5000));
    }
    expect(File('assets/fonts/OFL-Onest.txt').readAsStringSync(), contains('SIL Open Font License'));
    expect(File('lib/app.dart').readAsStringSync(), contains('fontFamilyFallback: kAppFontFallback'));
  });

  final Map<String, Widget Function()> screens = <String, Widget Function()>{
    'menü': () => const MenuScreen(),
    'ayarlar': () => const SettingsScreen(),
    // harita: bu test düzeninde (gerçek yazı tipi yükleyici + kök sayfa) test ortamı takılıyor; harita başlığı 8 dilde
    // visual_fixes_test'te, haritanın kendisi emülatör görüntülerinde kontrol edilir
    'mağaza': () => const ShopScreen(),
  };
  for (final String lang in kLangs) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
      for (final MapEntry<String, Widget Function()> sc in screens.entries) {
        testWidgets('taşma yok: ${sc.key} $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3× (gerçek yazı tipleri)', (WidgetTester t) async {
          await t.runAsync(_loadRealFonts);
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
          await _boot(t, lang, sc.value(), size: sz, scale: 1.3);
          // kaydırılabilir ekranlarda sona kadar in: aşağıdaki öğeler de çizilsin
          final Finder sc0 = find.byType(Scrollable);
          if (sc0.evaluate().isNotEmpty) {
            for (int i = 0; i < 12; i++) {
              await t.drag(sc0.first, const Offset(0, -400), warnIfMissed: false);
              await t.pump(const Duration(milliseconds: 100));
            }
          }
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await _end(t);
        });
      }
    }
  }
}
