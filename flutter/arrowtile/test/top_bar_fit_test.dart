// 1.3.0 üst çubuk taşma düzeltmesi (mağaza kareleri çekiminde bulundu, sahip onayı 2 Aralık 2026):
//  - oyun üst çubuğu: seviye başlığı ve "kalan ok: N" TEK satır, sayı her dilde tam görünür (eskiden de/es/pt/ru/ar'da kesiliyordu)
//  - alt araç çubuğu: düğme yazısında kelime ortadan bölünmez (eskiden ru "Подсказк/а", "Вместит/ь")
//  - günlük bulmaca takvimi: başlık tek satır; 360x640'ta "bugünün bulmacası" düğmesi kaydırmadan ekranda
// GERÇEK yazı tipleriyle (Readex Pro + Onest Kiril), 8 dil × 320x568 / 360x640 × yazı 1.0 / 1.3.
import 'dart:io';

import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/daily_dialogs.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:arrowtile/ui/widgets.dart' show FitText;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

bool _fontsLoaded = false;
void Function(FlutterErrorDetails)? _prevOnError;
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

Future<AppController> _boot(WidgetTester t, String lang, Size size, double scale, List<String> overflow) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    if (d.exceptionAsString().contains('overflowed')) {
      overflow.add(d.exceptionAsString().split('\n').first);
      return;
    }
    prev?.call(d);
  };
  _prevOnError = prev;
  addTearDown(() => FlutterError.onError = prev);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0;
  addTearDown(() => BoardModel.testClock = null);
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
  app.save.lang = lang;
  app.save.unlocked = 80;
  await t.pumpWidget(AppScope(
    controller: app,
    child: MaterialApp(
      navigatorKey: app.navKey,
      theme: ThemeData(fontFamily: kAppFont, fontFamilyFallback: kAppFontFallback),
      locale: Locale(lang),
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
  return app;
}

Future<void> _settle(WidgetTester t) async {
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

/// Paragrafı ekrandaki genişliğiyle yeniden yerleştirir (satır bilgisi için).
TextPainter _painter(RenderParagraph p) => TextPainter(
      text: p.text,
      textDirection: p.textDirection,
      textScaler: p.textScaler,
      maxLines: p.maxLines,
      textAlign: p.textAlign,
    )..layout(maxWidth: p.constraints.maxWidth); // paragrafın gerçekte aldığı genişlik

int _lines(RenderParagraph p) {
  final TextPainter tp = _painter(p);
  final int n = tp.computeLineMetrics().length;
  tp.dispose();
  return n;
}

/// Metnin satır sonları yalnızca boşlukta mı (kelime ortadan bölünmemiş mi)?
List<int> _midWordBreaks(RenderParagraph rp, String text) {
  final TextPainter p = _painter(rp);
  final List<int> bad = <int>[];
  int off = 0;
  while (off < text.length) {
    final TextRange line = p.getLineBoundary(TextPosition(offset: off));
    final int end = line.end;
    if (end <= off) break;
    if (end < text.length) {
      final bool space = RegExp(r'\s').hasMatch(text[end - 1]) || RegExp(r'\s').hasMatch(text[end]);
      if (!space) bad.add(end);
    }
    off = end;
    while (off < text.length && RegExp(r'\s').hasMatch(text[off])) {
      off++;
    }
  }
  p.dispose();
  return bad;
}

Rect _rectOf(WidgetTester t, Finder f) {
  final RenderBox b = t.renderObject<RenderBox>(f);
  final Offset o = b.localToGlobal(Offset.zero);
  // FittedBox içinde ölçeklenmiş metnin ekrandaki gerçek kutusu
  final Offset e = b.localToGlobal(b.size.bottomRight(Offset.zero));
  return Rect.fromPoints(o, e);
}

void main() {
  // Emülatörde bulunan hata (2 Aralık): ölçüm temadaki yazı stilini hesaba katmıyordu (cihazda daha dar varsayılan yazı tipi),
  // metin sığıyor sanılıp kesiliyordu. Burada temadaki stil (harf aralığı) metni genişletir; ölçüm onu görmezse metin taşar.
  testWidgets('FitText shrink: ölçüm temadaki yazı stiliyle yapılır (tema genişletse de kesilmez)', (WidgetTester t) async {
    for (final int lines in <int>[1, 2]) {
      await t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            key: const ValueKey<String>('box'),
            width: 120,
            child: DefaultTextStyle(
              style: const TextStyle(letterSpacing: 6, fontSize: 14),
              child: FitText('Übrige Pfeile: 18', style: const TextStyle(fontSize: 14), minFont: 11, maxLines: lines, shrink: true),
            ),
          ),
        ),
      ));
      final Finder f = find.byType(RichText);
      final RenderParagraph p = t.renderObject<RenderParagraph>(f);
      expect(p.didExceedMaxLines, isFalse, reason: 'maxLines=$lines');
      expect(_midWordBreaks(p, 'Übrige Pfeile: 18'), isEmpty, reason: 'maxLines=$lines');
      final Rect r = _rectOf(t, f);
      final Rect box = t.getRect(find.byKey(const ValueKey<String>('box')));
      expect(r.left, greaterThanOrEqualTo(box.left - 0.5), reason: 'maxLines=$lines');
      expect(r.right, lessThanOrEqualTo(box.right + 0.5), reason: 'maxLines=$lines');
    }
  });

  for (final String lang in kLangs) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
      for (final double scale in <double>[1.0, 1.3]) {
        final String tag = '$lang ${sz.width.toInt()}x${sz.height.toInt()} yazı $scale×';
        testWidgets('oyun üst çubuğu + araç çubuğu $tag: tek satır, sayı görünür, kelime bölünmez, taşma yok', (WidgetTester t) async {
          await t.runAsync(_loadRealFonts);
          final List<String> overflow = <String>[];
          final AppController app = await _boot(t, lang, sz, scale, overflow);
          final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
          app.navKey.currentState!.push(fadeRoute<void>(GameScreen(level: app.getLevel(60)!)));
          await _settle(t);
          FlutterError.onError = _prevOnError; // taşmalar toplandı; expect hataları test çerçevesine gitsin

          // başlık: tek satır
          final Finder title = find.descendant(of: find.byKey(const ValueKey<String>('game-title')), matching: find.text(loc.gameLevel(60)));
          expect(title, findsOneWidget);
          final RenderParagraph tp = t.renderObject<RenderParagraph>(title);
          expect(tp.didExceedMaxLines, isFalse);
          expect(_lines(tp), 1, reason: 'başlık tek satır olmalı');

          // kalan ok: tek satır, metnin tamamı (sayı dahil) kalpler/jetondan önce, ekranda
          final Finder arrowsKey = find.byKey(const ValueKey<String>('game-arrows-left'));
          final Finder arrows = find.descendant(of: arrowsKey, matching: find.byType(RichText));
          expect(arrows, findsOneWidget);
          final RenderParagraph ap = t.renderObject<RenderParagraph>(arrows);
          final String shown = ap.text.toPlainText();
          expect(shown, contains(RegExp(r'\d+')), reason: 'sayı metinde');
          expect(ap.didExceedMaxLines, isFalse, reason: '$shown kesildi');
          expect(_lines(ap), 1, reason: '$shown tek satır olmalı');
          final Rect ar = _rectOf(t, arrows);
          final Rect slot = _rectOf(t, arrowsKey);
          expect(ar.left, greaterThanOrEqualTo(slot.left - 0.5), reason: '$shown sola taşıyor');
          expect(ar.right, lessThanOrEqualTo(slot.right + 0.5), reason: '$shown sağa taşıyor');
          expect(ar.left, greaterThanOrEqualTo(0));
          expect(ar.right, lessThanOrEqualTo(sz.width));

          // araç çubuğu: düğme yazıları kelime ortasından bölünmez
          for (final String label in <String>[loc.gameHint, loc.gameRestart, loc.gameFit, loc.gameZoomDefault]) {
            final Finder f = find.text(label);
            for (final Element e in f.evaluate()) {
              final RenderParagraph p = e.findRenderObject()! as RenderParagraph;
              expect(_midWordBreaks(p, label), isEmpty, reason: '"$label" kelime ortasından bölündü');
              expect(p.didExceedMaxLines, isFalse, reason: '"$label" kesildi');
            }
          }
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await _end(t);
        });
      }
    }
  }

  for (final String lang in kLangs) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
      for (final double scale in <double>[1.0, 1.3]) {
        final String tag = '$lang ${sz.width.toInt()}x${sz.height.toInt()} yazı $scale×';
        testWidgets('günlük takvim $tag: başlık tek satır, taşma yok', (WidgetTester t) async {
          await t.runAsync(_loadRealFonts);
          final List<String> overflow = <String>[];
          final AppController app = await _boot(t, lang, sz, scale, overflow);
          final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
          final BuildContext ctx = app.navKey.currentContext!;
          openCalendar(ctx);
          await _settle(t);
          FlutterError.onError = _prevOnError; // taşmalar toplandı; expect hataları test çerçevesine gitsin
          final Finder title = find.descendant(of: find.byKey(const ValueKey<String>('dp-title')), matching: find.text(loc.dpTitle));
          expect(title, findsOneWidget);
          final RenderParagraph p = t.renderObject<RenderParagraph>(title);
          expect(_lines(p), 1, reason: 'takvim başlığı tek satır olmalı');
          final Rect r = _rectOf(t, title);
          expect(r.left, greaterThanOrEqualTo(0));
          expect(r.right, lessThanOrEqualTo(sz.width));
          // mağaza karesi boyutu (1080x1920 = 360x640 dp), normal yazı: oyna düğmesi kaydırmadan ekranda
          if (sz.width == 360 && scale == 1.0) {
            final Finder play = find.text(loc.dpPlay);
            expect(play, findsWidgets);
            expect(t.getRect(play.last).bottom, lessThanOrEqualTo(sz.height), reason: 'oyna düğmesi ekran dışında');
          }
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await _end(t);
        });
      }
    }
  }
}
