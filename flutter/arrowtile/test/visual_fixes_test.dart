// 1.3.0 "küçük görsel düzeltmeler" (sahip kararı 30 Kasım 2026):
//  (a) öğretici kutusu açıkken zorluk rozeti (TierBadge) gizli — kutu rozetin 2 px altından başladığından üstünden taşıyordu;
//      öğretici bitince / öğreticisiz seviyede rozet görünür.
//  (b) harita başlığı her dilde TEK satır; sığmazsa orantılı küçülür, kesilmez.
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/ui/board_painter.dart';
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/game_screen.dart';
import 'package:arrowtile/ui/screens/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';

Future<AppController> _boot(WidgetTester t, String lang, {Size size = const Size(412, 915), double scale = 1.0}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  // test yazı tipi (Ahem) çok geniştir: harita bölüm kartlarındaki taşma bu testin konusu değil
  final void Function(FlutterErrorDetails)? prev = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    prev?.call(d);
  };
  addTearDown(() => FlutterError.onError = prev);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  BoardModel.testClock = () => t.binding.clock.now().microsecondsSinceEpoch / 1000.0;
  addTearDown(() => BoardModel.testClock = null);
  final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform())))!;
  app.save.lang = lang;
  await t.pumpWidget(AppScope(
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
      home: const Scaffold(body: SizedBox.expand()),
    ),
  ));
  return app;
}

Future<void> _push(WidgetTester t, AppController app, Widget w) async {
  app.navKey.currentState!.push(fadeRoute<void>(w));
  for (int i = 0; i < 6; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _end(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 5));
}

void main() {
  testWidgets('(a) seviye 1 öğreticisi açıkken zorluk rozeti yok', (WidgetTester t) async {
    final AppController app = await _boot(t, 'tr');
    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));
    expect(app.getLevel(1)!.diff, isNotNull, reason: 'seviye 1 bir zorluk kademesi taşımalı');
    await _push(t, app, GameScreen(level: app.getLevel(1)!));
    expect(find.text(tr.tutTap), findsOneWidget, reason: 'öğretici kutusu açık');
    expect(find.byType(TierBadge), findsNothing);
    await _end(t);
  });

  testWidgets('(a) öğretici bitmişse rozet görünür', (WidgetTester t) async {
    final AppController app = await _boot(t, 'tr');
    app.save.tutorialDone.add(1);
    await _push(t, app, GameScreen(level: app.getLevel(1)!));
    expect(find.byType(TierBadge), findsOneWidget);
    await _end(t);
  });

  for (final String lang in kLangs /* 1.3.0: 8 dil */) {
    for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640), const Size(412, 915)]) {
      testWidgets('(b) harita başlığı $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3×: tek satır, kesilmez', (WidgetTester t) async {
        final AppController app = await _boot(t, lang, size: sz, scale: 1.3);
        await _push(t, app, const MapScreen());
        final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
        final Finder title = find.descendant(of: find.byKey(const ValueKey<String>('map-title')), matching: find.text(loc.mapTitle));
        expect(title, findsOneWidget);
        final RenderParagraph p = t.renderObject<RenderParagraph>(title);
        expect(p.didExceedMaxLines, isFalse);
        final double lineH = p.getFullHeightForCaret(TextPosition(offset: 0));
        expect(p.size.height, lessThan(lineH * 1.6), reason: 'tek satır olmalı (yükseklik ${p.size.height}, satır $lineH)');
        // FittedBox içinde: metnin tamamı ölçeklenmiş hâliyle kutuya sığar (kesilme yok)
        final RenderBox box = t.renderObject<RenderBox>(find.byKey(const ValueKey<String>('map-title')));
        final Rect r = t.getRect(title);
        final Rect b = Rect.fromLTWH(box.localToGlobal(Offset.zero).dx, box.localToGlobal(Offset.zero).dy, box.size.width, box.size.height);
        expect(r.left, greaterThanOrEqualTo(b.left - 0.5));
        expect(r.right, lessThanOrEqualTo(b.right + 0.5));
        await _end(t);
      });
    }
  }
}
