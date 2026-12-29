// Menü kelime kırılması düzeltmesi (sahip bildirimi, 1.4.0, telefonda yazı boyutu "büyük"):
// 2×2 menü düğmelerinde "Mağaz|a", "Sıralam|a" gibi harf arasından bölünme olmamalı; sığmazsa yazı küçülür (FittedBox).
// GERÇEK yazı tipleriyle, 8 dil × 320x568 / 360x640 × yazı 1.0 / 1.3 / 1.5 / 2.0; menü + mağaza + ayarlar.
import 'dart:io';
import 'dart:math' as math;

import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/screens/shop_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:arrowtile/ui/widgets.dart' show AppButton, FitText;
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
      final bool space = RegExp(r'[\s\-/]').hasMatch(text[end - 1]) || RegExp(r'\s').hasMatch(text[end]);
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


/// Ekranda kurulu tüm düğme/FitText yazıları: kelime ortasından bölünme, kesilme ve düğme dışına taşma yok.
List<String> _check(WidgetTester t, Size sz) {
  final List<String> bad = <String>[];
  final Set<RenderParagraph> seen = <RenderParagraph>{};
  for (final Type host in <Type>[AppButton, FitText]) {
    for (final Element e in find.descendant(of: find.byType(host), matching: find.byType(RichText)).evaluate()) {
      final RenderParagraph p = e.findRenderObject()! as RenderParagraph;
      if (!seen.add(p) || !p.attached || !p.hasSize) continue;
      final String text = p.text.toPlainText();
      if (text.trim().isEmpty) continue;
      final List<int> mid = _midWordBreaks(p, text);
      if (mid.isNotEmpty) bad.add('"$text" kelime ortasından bölündü (konum $mid)');
      if (p.didExceedMaxLines) bad.add('"$text" kesildi');
    }
  }
  for (final Element e in find.byType(AppButton).evaluate()) {
    final RenderBox b = e.findRenderObject()! as RenderBox;
    if (!b.attached || !b.hasSize) continue;
    final Rect br = b.localToGlobal(Offset.zero) & b.size;
    if (br.height < 48 - 0.5 && (e.widget as AppButton).kind.name != 'tiny') {
      bad.add('"${(e.widget as AppButton).label}" dokunma alanı ${br.height.toStringAsFixed(1)} dp (<48)');
    }
    for (final Element te in find.descendant(of: find.byElementPredicate((Element x) => x == e), matching: find.byType(RichText)).evaluate()) {
      final RenderBox tb = te.findRenderObject()! as RenderBox;
      final Rect r = Rect.fromPoints(tb.localToGlobal(Offset.zero), tb.localToGlobal(tb.size.bottomRight(Offset.zero)));
      if (r.left < br.left - 0.5 || r.right > br.right + 0.5) {
        bad.add('"${(e.widget as AppButton).label}" yazısı düğmeden taşıyor');
      }
    }
  }
  return bad;
}

Future<List<String>> _scan(WidgetTester t, Size sz) async {
  final List<String> bad = <String>[..._check(t, sz)];
  // kaydırılabilir ekranlarda aşağı inerek tembel kurulan düğmeleri de denetle
  final Finder sc = find.byType(Scrollable);
  for (int i = 0; i < 12 && sc.evaluate().isNotEmpty; i++) {
    final ScrollableState s = t.state<ScrollableState>(sc.first);
    if (s.position.pixels >= s.position.maxScrollExtent - 1) break;
    s.position.jumpTo(math.min(s.position.pixels + sz.height * 0.6, s.position.maxScrollExtent));
    await t.pump(const Duration(milliseconds: 50));
    bad.addAll(_check(t, sz));
  }
  return bad.toSet().toList();
}

const List<String> _screens = <String>['menü', 'mağaza', 'ayarlar'];
Widget _screen(String s) => switch (s) {
      'menü' => const MenuScreen(),
      'mağaza' => const ShopScreen(),
      _ => const SettingsScreen(),
    };

void main() {
  for (final String lang in kLangs) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
      for (final double scale in <double>[1.0, 1.3, 1.5, 2.0]) {
        final String tag = '$lang ${sz.width.toInt()}x${sz.height.toInt()} yazı $scale×';
        testWidgets('düğme yazıları $tag: menü + mağaza + ayarlar — kelime bölünmez, kesilmez, taşmaz', (WidgetTester t) async {
          await t.runAsync(_loadRealFonts);
          final List<String> overflow = <String>[];
          final AppController app = await _boot(t, lang, sz, scale, overflow);
          final List<String> bad = <String>[];
          for (final String s in _screens) {
            app.navKey.currentState!.push(fadeRoute<void>(_screen(s)));
            await _settle(t);
            bad.addAll((await _scan(t, sz)).map((String m) => '[$s] $m'));
            app.navKey.currentState!.pop();
            await _settle(t);
          }
          FlutterError.onError = _prevOnError;
          expect(bad, isEmpty, reason: bad.join('\n'));
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await _end(t);
        });
      }
    }
  }
}
