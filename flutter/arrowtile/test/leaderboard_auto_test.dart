// 1.4.1 (docs/31 karar 15): sıralamaya otomatik katılım.
//  - 1.4.0 kaydı → 1.4.1 geçişi (yeni alanlar yoksa false; diğer alanlar aynen)
//  - Otomatik katılım YALNIZ: Play Games sessiz girişi hazır + UMP gizlilik durumu == notRequired + optedOut=false
//  - required / unknown / Play Games hesabı yok / optedOut=true → otomatik katılım yok
//  - Otomatik yol signIn() ÇAĞIRMAZ; optedOut'a dokunmaz
//  - Ayrıl / "Şimdi değil" → optedOut=true; elle katılım / "Evet, katıl" → optedOut=false
//  - Ana menüde tek seferlik pencere (Tamam / Ayarlar); menü en üstte değilken çıkmaz; görmeden ayrılırsa çıkmaz
//  - Ayarlar'da katılmış oyuncuya ad notu (lbNameNote)
//  - Taşma: yeni metinler 8 dil × 320x568 / 360x640 × yazı 1.3× (gerçek yazı tipleri)
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:arrowtile/ui/flow.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _now = DateTime.utc(2026, 12, 15, 12); // Salı

/// 1.4.0 sürümünün yazdığı sıralama kaydı (optedOut / autoShown alanları yok).
Map<String, Object?> _lb140({bool joined = false, String? acct}) => <String, Object?>{
      'v': 1,
      'joined': joined,
      'salt': _salt,
      if (acct != null) 'acct': acct,
      'init': true,
      'wk': '2026-12-13',
      'wp': 300,
      'tot': 1200,
      'dirty': false,
    };

const String _salt = '0123456789abcdef0123456789abcdef';

Future<LeaderboardController> _ctl(FakePlayGames api, {Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

Future<Map<String, dynamic>> _saved() async =>
    jsonDecode((await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!) as Map<String, dynamic>;

/// Otomatik katılım koşulları: sessiz giriş hazır + gizlilik durumu notRequired.
Future<void> _eligible(LeaderboardController lb, FakePlayGames api) async {
  api.authenticated = true;
  await lb.start();
  lb.onPrivacyRequirement(LbPrivacy.notRequired);
  await Future<void>.delayed(Duration.zero);
  await lb.flush();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kayıt geçişi', () {
    test('1.4.0 kaydı (katılmamış) → 1.4.1: yeni alanlar false; toplam, hafta, tuz aynen', () async {
      final Map<String, Object?> old = _lb140();
      final LbState s = LbState.fromJson(old, () => 'ffffffffffffffff');
      expect(s.optedOut, isFalse);
      expect(s.autoShown, isFalse);
      final FakePlayGames api = FakePlayGames();
      await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(old)});
      final Map<String, dynamic> j = await _saved();
      expect(j['out'], false);
      expect(j['autoShown'], false);
      expect(j['autoPend'], false);
      for (final String k in <String>['v', 'joined', 'salt', 'init', 'wk', 'wp', 'tot', 'dirty']) {
        expect(j[k], old[k], reason: '$k aynen kalmalı');
      }
    });

    test('1.4.0 kaydı (katılmış) → 1.4.1: katılım ve hesap özeti korunur, otomatik yol çalışmaz', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final String h = lbAccountHash(_salt, 'player-A');
      final LeaderboardController lb = await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(_lb140(joined: true, acct: h))});
      expect(lb.st.joined, isTrue);
      expect(lb.st.acct, h);
      expect(lb.st.optedOut, isFalse);
      await _eligible(lb, api);
      expect(lb.showAutoNotice, isFalse, reason: 'zaten katılmış oyuncuya pencere çıkmaz');
      expect(api.signInCalls, 0);
    });

    test('yeni alanlar kayda yazılır ve yeniden açılışta okunur', () async {
      final LbState s = LbState.fromJson(_lb140(), () => 'ffffffffffffffff')
        ..optedOut = true
        ..autoShown = true;
      final LbState r = LbState.fromJson(jsonDecode(jsonEncode(s.toJson())), () => 'ffffffffffffffff');
      expect(r.optedOut, isTrue);
      expect(r.autoShown, isTrue);
      expect(LbState.fromJson(_lb140(), () => 'ffffffffffffffff').autoPending, isFalse, reason: '1.4.0 kaydında yok → false');
    });
  });

  group('otomatik katılım', () {
    test('notRequired + sessiz giriş hazır → katılır; signIn çağrılmaz; puan gönderilir; optedOut değişmez; pencere bekler', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      expect(lb.st.joined, isTrue);
      expect(api.signInCalls, 0, reason: 'otomatik yol giriş penceresi açmaz (karar 15)');
      expect(lb.playerName, 'Oyuncu A');
      expect(lb.st.acct, lbAccountHash(lb.st.salt, 'player-A'));
      expect(lb.st.optedOut, isFalse);
      expect(api.submitted.map(((String, int) e) => e.$2), containsAll(<int>[1200, 16]));
      expect(lb.showAutoNotice, isTrue);
      final Map<String, dynamic> j = await _saved();
      expect(j['joined'], true);
      expect(j['autoShown'], false);
    });

    test('gizlilik durumu sırası fark etmez: önce notRequired, sonra Play Games hazır → katılır', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      lb.onPrivacyRequirement(LbPrivacy.notRequired);
      await lb.start(); // oturum kapalı
      expect(lb.st.joined, isFalse);
      api.authenticated = true;
      await lb.refresh(); // uygulamaya dönüş
      expect(lb.st.joined, isTrue);
      expect(api.signInCalls, 0);
    });

    for (final LbPrivacy p in <LbPrivacy>[LbPrivacy.required, LbPrivacy.unknown]) {
      test('gizlilik durumu ${p.name} → otomatik katılım yok, oyuncu okunmaz', () async {
        final FakePlayGames api = FakePlayGames()..authenticated = true;
        final LeaderboardController lb = await _ctl(api);
        await lb.start();
        lb.onPrivacyRequirement(p);
        await Future<void>.delayed(Duration.zero);
        expect(await lb.tryAutoJoin(), isFalse);
        expect(lb.st.joined, isFalse);
        expect(api.playerCalls, 0);
        expect(api.submitted, isEmpty);
        expect(lb.showAutoNotice, isFalse);
      });
    }

    test('onay bilgisi güncellemesi hiç bitmezse (durum gelmez) → katılım yok', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      expect(lb.privacy, LbPrivacy.unknown);
      expect(lb.st.joined, isFalse);
      expect(api.playerCalls, 0);
    });

    test('notRequired ama Play Games hesabı yok / oturum kapalı → katılım yok, giriş penceresi açılmaz', () async {
      final FakePlayGames api = FakePlayGames(); // authenticated=false
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      lb.onPrivacyRequirement(LbPrivacy.notRequired);
      await Future<void>.delayed(Duration.zero);
      expect(lb.st.joined, isFalse);
      expect(api.signInCalls, 0);
      expect(api.playerCalls, 0);
    });

    test('optedOut=true iken (kendisi ayrılmış) otomatik katılım olmaz', () async {
      final FakePlayGames api = FakePlayGames();
      final Map<String, Object?> old = _lb140()..['out'] = true;
      final LeaderboardController lb = await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(old)});
      expect(lb.st.optedOut, isTrue);
      await _eligible(lb, api);
      expect(lb.st.joined, isFalse);
      expect(api.playerCalls, 0);
      expect(api.submitted, isEmpty);
    });

    test('ayrıl → optedOut=true, otomatik yeniden eklenmez; elle katıl → optedOut=false', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      expect(lb.st.joined, isTrue);
      lb.markAutoShown();
      lb.leave();
      expect(lb.st.optedOut, isTrue);
      expect((await _saved())['out'], true);
      await lb.refresh();
      lb.onPrivacyRequirement(LbPrivacy.notRequired);
      await Future<void>.delayed(Duration.zero);
      expect(await lb.tryAutoJoin(), isFalse);
      expect(lb.st.joined, isFalse);
      expect(await lb.join(), isTrue);
      expect(lb.st.joined, isTrue);
      expect(lb.st.optedOut, isFalse);
      expect(lb.showAutoNotice, isFalse, reason: 'elle katılımda pencere yok');
      expect(api.signInCalls, 0, reason: 'oturum zaten açıktı');
    });

    test('pencere görülmeden uygulama kapanırsa: bekleyen pencere kayıtta kalır, sonraki açılışta çıkar', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      expect(lb.showAutoNotice, isTrue);
      expect((await _saved())['autoPend'], true);
      final SaveStore store = await SaveStore.open(); // yeniden açılış (bellek sıfır)
      final LeaderboardController lb2 =
          LeaderboardController(store: store, api: api, stars: () => <int, int>{1: 3, 16: 3}, clock: () => _now);
      expect(lb2.showAutoNotice, isTrue);
      lb2.markAutoShown();
      expect((await _saved())['autoPend'], false);
      expect(lb2.showAutoNotice, isFalse);
    });

    test('pencere görülmeden ayrılırsa gösterilmez', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      expect(lb.showAutoNotice, isTrue);
      lb.leave();
      expect(lb.showAutoNotice, isFalse);
    });

    test('pencere bir kez: gösterilince kayda yazılır; yeniden açılışta / ayrılıp elle katılınca tekrar çıkmaz', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      lb.markAutoShown();
      expect(lb.showAutoNotice, isFalse);
      expect((await _saved())['autoShown'], true);
      // yeniden açılış (aynı kayıt): katılmış, pencere yok
      final SaveStore store = await SaveStore.open();
      final LeaderboardController lb2 =
          LeaderboardController(store: store, api: api, stars: () => <int, int>{1: 3, 16: 3}, clock: () => _now);
      await _eligible(lb2, api);
      expect(lb2.st.joined, isTrue);
      expect(lb2.st.autoShown, isTrue);
      expect(lb2.showAutoNotice, isFalse);
    });

    test('"Şimdi değil" (farklı hesap) → optedOut=true; "Evet, katıl" → optedOut=false', () async {
      for (final bool accept in <bool>[false, true]) {
        final FakePlayGames api = FakePlayGames()..authenticated = true;
        final Map<String, Object?> old = _lb140(joined: true, acct: lbAccountHash(_salt, 'player-OLD'));
        final LeaderboardController lb = await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(old)});
        await lb.start();
        expect(lb.changedName, 'Oyuncu A');
        if (accept) {
          lb.acceptChangedAccount();
          expect(lb.st.optedOut, isFalse);
          expect(lb.st.joined, isTrue);
        } else {
          lb.declineChangedAccount();
          expect(lb.st.optedOut, isTrue);
          lb.onPrivacyRequirement(LbPrivacy.notRequired);
          await Future<void>.delayed(Duration.zero);
          expect(lb.st.joined, isFalse, reason: '"Şimdi değil" diyen otomatik eklenmez');
        }
        expect(api.signInCalls, 0);
      }
    });

    test('ilerlemeyi sıfırla: optedOut ve autoShown korunur', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      await _eligible(lb, api);
      lb.markAutoShown();
      lb.leave();
      lb.onProgressReset();
      expect(lb.st.optedOut, isTrue);
      expect(lb.st.autoShown, isTrue);
    });
  });

  group('ekranlar', () {
    Future<(AppController, FakePlayGames)> boot(WidgetTester t, {String lang = 'tr', Size size = const Size(390, 844), double scale = 1.0}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlayGames pg = FakePlayGames()..me = PgPlayerName.value;
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = lang;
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
          home: const MenuScreen(),
        ),
      ));
      await t.pump(const Duration(milliseconds: 400));
      return (app, pg);
    }

    Future<void> autoJoin(WidgetTester t, AppController app, FakePlayGames pg) async {
      pg.authenticated = true;
      await t.runAsync(() async {
        await app.lb.start();
        app.lb.onPrivacyRequirement(LbPrivacy.notRequired);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    Finder k(String s) => find.byKey(ValueKey<String>(s));
    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));

    testWidgets('menü: otomatik katılımdan sonra pencere bir kez (ad yazılı); Tamam → kapanır, bir daha çıkmaz', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      expect(k('lb-auto-notice'), findsNothing);
      await autoJoin(t, app, pg);
      expect(k('lb-auto-notice'), findsOneWidget);
      expect(find.text(tr.lbAutoTitle), findsOneWidget);
      expect(find.text(tr.lbAutoText(PgPlayerName.name)), findsOneWidget);
      expect(pg.signInCalls, 0);
      await t.tap(k('lb-auto-ok'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-auto-notice'), findsNothing);
      expect(app.lb.st.autoShown, isTrue);
      await t.runAsync(() => app.lb.refresh());
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-auto-notice'), findsNothing);
      await end(t);
    });

    testWidgets('menü penceresi → Ayarlar açılır; katılmış oyuncuda ad notu görünür', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await autoJoin(t, app, pg);
      await t.tap(k('lb-auto-settings'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-auto-notice'), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
      await t.scrollUntilVisible(k('set-lb-namenote'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text(tr.lbNameNote), findsOneWidget);
      expect(find.text(tr.lbSignedAs(PgPlayerName.name)), findsOneWidget);
      await end(t);
    });

    testWidgets('menü en üstte değilken (ör. seviye / başka ekran) pencere çıkmaz; menüye dönünce çıkar', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      app.navKey.currentState!.push(fadeRoute<void>(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await autoJoin(t, app, pg);
      expect(app.lb.st.joined, isTrue);
      expect(k('lb-auto-notice'), findsNothing);
      expect(app.lb.st.autoShown, isFalse);
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-auto-notice'), findsOneWidget);
      await end(t);
    });

    testWidgets('pencereyi görmeden Ayarlar\'dan ayrılırsa menüde pencere çıkmaz', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      app.navKey.currentState!.push(fadeRoute<void>(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await autoJoin(t, app, pg);
      app.lb.leave();
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-auto-notice'), findsNothing);
      expect(app.lb.st.optedOut, isTrue);
      await end(t);
    });

    testWidgets('gizlilik durumu required → menüde pencere yok, katılım yok; Ayarlar\'da ad notu yok', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      pg.authenticated = true;
      await t.runAsync(() async {
        await app.lb.start();
        app.lb.onPrivacyRequirement(LbPrivacy.required);
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.st.joined, isFalse);
      expect(k('lb-auto-notice'), findsNothing);
      app.navKey.currentState!.push(fadeRoute<void>(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await t.scrollUntilVisible(k('set-lb-join'), 300, scrollable: find.byType(Scrollable).first);
      expect(k('set-lb-namenote'), findsNothing);
      await end(t);
    });

    // Taşma: yeni 3 metin, 8 dil × 2 ekran × yazı 1.3×, gerçek yazı tipleriyle
    for (final String lang in kLangs) {
      for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
        testWidgets('taşma yok: otomatik katılım penceresi + Ayarlar ad notu — $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3×',
            (WidgetTester t) async {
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
          final (AppController app, FakePlayGames pg) = await boot(t, lang: lang, size: sz, scale: 1.3);
          final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
          await autoJoin(t, app, pg);
          expect(k('lb-auto-notice'), findsOneWidget);
          final List<String> bad = <String>[
            ..._textProblems(t, find.byKey(const ValueKey<String>('lb-auto-notice')),
                <String>[loc.lbAutoTitle, loc.lbAutoText(PgPlayerName.name), loc.commonOk, loc.menuSettings]),
          ];
          for (final String b in <String>['lb-auto-ok', 'lb-auto-settings']) {
            if (t.getRect(k(b)).height < 48 - 0.5) bad.add('$b dokunma alanı < 48');
            if (t.getRect(k(b)).right > sz.width || t.getRect(k(b)).left < 0) bad.add('$b ekran dışında');
          }
          await t.ensureVisible(k('lb-auto-settings')); // dar ekranda pencere kendi içinde kayar
          await t.pump(const Duration(milliseconds: 100));
          await t.tap(k('lb-auto-settings'));
          await t.pump();
          await t.pump(const Duration(milliseconds: 600));
          expect(find.byType(SettingsScreen), findsOneWidget);
          await t.scrollUntilVisible(k('set-lb-namenote'), 200, scrollable: find.byType(Scrollable).first);
          await t.pump(const Duration(milliseconds: 100));
          bad.addAll(_textProblems(t, find.byKey(const ValueKey<String>('set-lb-namenote')), <String>[loc.lbNameNote]));
          bad.addAll(_textProblems(t, find.byKey(const ValueKey<String>('set-lb-status')), <String>[loc.lbSignedAs(PgPlayerName.name)]));
          final Rect note = t.getRect(k('set-lb-namenote'));
          if (note.left < 0 || note.right > sz.width) bad.add('ad notu ekrandan taşıyor');
          FlutterError.onError = prev;
          expect(bad, isEmpty, reason: bad.join('\n'));
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await end(t);
        });
      }
    }
  });
}

/// Play Games oyuncu adı en çok 15 karakter; taşma testinde en uzun hâli kullanılır.
abstract final class PgPlayerName {
  static const String name = 'OyuncuAdı123456';
  static const PgPlayer value = PgPlayer('player-A', name);
}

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

/// [of] altındaki yazılar: beklenen metinler tam görünüyor mu, kesilmiş mi, kelime ortasından bölünmüş mü?
List<String> _textProblems(WidgetTester t, Finder of, List<String> expected) {
  final List<String> bad = <String>[];
  final List<String> seen = <String>[];
  for (final Element e in find.descendant(of: of, matching: find.byType(RichText), matchRoot: true).evaluate()) {
    final RenderParagraph p = e.findRenderObject()! as RenderParagraph;
    if (!p.attached || !p.hasSize) continue;
    final String text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    seen.add(text);
    if (p.didExceedMaxLines) bad.add('"$text" kesildi');
    final List<int> mid = _midWordBreaks(p, text);
    if (mid.isNotEmpty) bad.add('"$text" kelime ortasından bölündü (konum $mid)');
  }
  for (final String x in expected) {
    if (!seen.contains(x)) bad.add('"$x" ekranda tam görünmüyor');
  }
  return bad;
}

List<int> _midWordBreaks(RenderParagraph rp, String text) {
  final TextPainter p = TextPainter(
    text: rp.text,
    textDirection: rp.textDirection,
    textScaler: rp.textScaler,
    maxLines: rp.maxLines,
    textAlign: rp.textAlign,
  )..layout(maxWidth: rp.constraints.maxWidth);
  final List<int> bad = <int>[];
  int off = 0;
  while (off < text.length) {
    final TextRange line = p.getLineBoundary(TextPosition(offset: off));
    final int end = math.max(line.end, off);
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
