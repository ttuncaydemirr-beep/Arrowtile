// 1.2.4: gizlilik ekranı taşma testi — uzun Almanca ve Arapça (RTL) metin, küçük telefon ekranı ve büyük yazı boyutu.
// Yeni onay cümlesi (privacyPAnalytics sonu) ekranda kaydırılarak görünür olmalı; hiçbir "overflowed" hatası olmamalı.
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/screens/privacy_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

/// Yeni onay cümlesinden her dilde ayırt edici bir parça (Sohbet'in 1.2.4 metni).
const Map<String, String> _consent = <String, String>{
  'tr': 'reklamlar ise onay formunda seçimini yaptıktan sonra başlar',
  'en': 'ads start after you make your choice in the consent form',
  'de': 'Werbung startet, nachdem du im Einwilligungsformular deine Wahl getroffen hast',
  'ar': 'أما الإعلانات فتبدأ بعد أن تحدد اختيارك في نموذج الموافقة',
  // 1.3.0 (Sohbet çevirileri)
  'es': 'los anuncios empiezan después de que elijas en el formulario de consentimiento',
  'pt': 'os anúncios começam depois que você faz sua escolha no formulário de consentimento',
  'ru': 'реклама появляется после того, как ты сделаешь выбор в форме согласия',
  'id': 'iklan baru muncul setelah kamu memilih di formulir persetujuan',
};

void main() {
  test('ARB: yeni onay cümlesi tüm dillerde var, eski "yalnızca onay verirsen başlar" (reklamlar dahil) ifadesi yok', () {
    for (final String lang in _consent.keys) {
      final String an = lookupAppLocalizations(Locale(lang)).privacyPAnalytics;
      expect(an, contains(_consent[lang]!), reason: lang);
    }
    expect(lookupAppLocalizations(const Locale('tr')).privacyPAnalytics, isNot(contains('Analytics ve reklamlar ise')));
    expect(lookupAppLocalizations(const Locale('en')).privacyPAnalytics, isNot(contains('Analytics and ads wait')));
  });

  for (final String lang in <String>['de', 'ar', 'tr', 'en', 'es', 'pt', 'ru', 'id']) { // 1.3.0: 8 dil
    for (final Size size in <Size>[const Size(320, 568), const Size(360, 640)]) {
      testWidgets('gizlilik ekranı $lang ${size.width.toInt()}x${size.height.toInt()} yazı 1.3×: taşma yok, onay cümlesi görünür',
          (WidgetTester t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1.0;
        addTearDown(t.view.reset);
        final List<String> overflows = <String>[];
        final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails d) {
          if (d.exceptionAsString().contains('overflowed')) {
            overflows.add(d.exceptionAsString().split('\n').first);
            return;
          }
          prev?.call(d);
        };
        addTearDown(() => FlutterError.onError = prev);
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
        app.save.lang = lang;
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
            builder: (BuildContext c, Widget? child) =>
                MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
            home: const PrivacyScreen(),
          ),
        ));
        await t.pump(const Duration(milliseconds: 300));
        if (lang == 'ar') {
          expect(Directionality.of(t.element(find.byType(PrivacyScreen))), TextDirection.rtl);
        }
        final Finder sentence = find.textContaining(_consent[lang]!, findRichText: true);
        await t.scrollUntilVisible(sentence, 300, scrollable: find.byType(Scrollable).first);
        await t.pump();
        expect(sentence, findsOneWidget);
        expect(overflows, isEmpty, reason: overflows.join('\n'));
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 5));
      });
    }
  }

  // 1.4.0 Faz B (docs/36): Sıralama (Play Games) ve Davet bölümleri, Analiz'den sonra; 320 px, yazı 1.3×, 8 dil: taşma yok, sona kadar okunur
  Future<AppController> bootPrivacy(WidgetTester t, String lang, Size size, double scale) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
    app.save.lang = lang;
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
        builder: (BuildContext c, Widget? child) =>
            MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
        home: const PrivacyScreen(),
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    return app;
  }

  for (final String lang in <String>['de', 'ar', 'tr', 'en', 'es', 'pt', 'ru', 'id']) {
    testWidgets('1.4.0 gizlilik ($lang): Sıralama ve Davet bölümleri Analiz\'den sonra, Satın alımlardan önce', (WidgetTester t) async {
      // çok uzun görünüm: tüm bölümler aynı anda çizilir, sıraları ölçülür
      await bootPrivacy(t, lang, const Size(360, 30000), 1.0);
      final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
      final List<String> heads = <String>[loc.privacyHAnalytics, loc.privacyHGames, loc.privacyHInvite, loc.privacyHBuy];
      final List<double> ys = <double>[for (final String h in heads) t.getTopLeft(find.text(h)).dy];
      for (int i = 1; i < ys.length; i++) {
        expect(ys[i], greaterThan(ys[i - 1]), reason: '$lang: ${heads[i]} ${heads[i - 1]} bölümünden sonra olmalı');
      }
      expect(find.textContaining(loc.privacyPGames, findRichText: true), findsOneWidget);
      expect(find.textContaining(loc.privacyPInvite, findRichText: true), findsOneWidget);
      expect(find.textContaining(loc.privacyPData, findRichText: true), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    });

    for (final Size size in <Size>[const Size(320, 568), const Size(360, 640)]) {
      testWidgets('1.4.0 gizlilik $lang ${size.width.toInt()}x${size.height.toInt()} yazı 1.3×: yeni bölümler taşmadan sona kadar okunur',
          (WidgetTester t) async {
        final List<String> overflows = <String>[];
        final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
        FlutterError.onError = (FlutterErrorDetails d) {
          if (d.exceptionAsString().contains('overflowed')) {
            overflows.add(d.exceptionAsString().split('\n').first);
            return;
          }
          prev?.call(d);
        };
        addTearDown(() => FlutterError.onError = prev);
        await bootPrivacy(t, lang, size, 1.3);
        final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
        for (final String h in <String>[loc.privacyHGames, loc.privacyHInvite, loc.privacyHContact]) {
          final Finder f = find.text(h);
          await t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
          await t.pump();
          expect(f, findsOneWidget, reason: '$lang: $h');
        }
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump(const Duration(seconds: 5));
        FlutterError.onError = prev;
        expect(overflows, isEmpty, reason: overflows.join('\n'));
      });
    }
  }
}
