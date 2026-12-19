// 1.4.1 (docs/43 karar 17): sıralamaya açık katılım (otomatik katılımın yerine).
//  - Kimse kendiliğinden eklenmez; sessiz Google oturumu katılım sayılmaz
//  - Seçimden önce sıfır sıralama / kimlik / arkadaş çağrısı (sahte servisle sayaç)
//  - Soru: en az bir seviye bittikten sonra ana menüde bir kez; Katıl (hesap hazır / giriş gerekli / giriş başarısız),
//    Hayır teşekkürler, kapatma → bir daha sorulmaz; iki düğme eşit; gizlilik bağlantısı
//  - Kayıt: out/outAt/outVer/asked/joinedAt/joinedVer; 1.4.0 kayıtlarından geçiş (joined=true aynı hesap, joined=false,
//    farklı hesap); geliştirme dalının autoShown/autoPend alanları yok sayılır
//  - Çevrimdışı katılım + yeniden bağlanınca gönderim; ayrılınca bekleyen gönderim kesilir; hesap değişimi
//  - Arkadaş izni reddi / geri alınması → Herkes ve oyun etkilenmez
//  - Taşma: soru penceresi 8 dil × 320x568 / 360x640 × yazı 1.3× (gerçek yazı tipleri), düğmeler eşit genişlik
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:arrowtile/config/ads_config.dart' show AppInfo;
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
import 'package:arrowtile/ui/screens/privacy_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:arrowtile/ui/tokens.dart';
import 'package:arrowtile/ui/widgets.dart' show AppButton;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _now = DateTime.utc(2026, 12, 15, 12); // Salı
const String _salt = '0123456789abcdef0123456789abcdef';

/// 1.4.0 sürümünün yazdığı sıralama kaydı (out / asked / joinedAt alanları yok).
Map<String, Object?> _lb140({bool joined = false, String? acct, bool dirty = false}) => <String, Object?>{
      'v': 1,
      'joined': joined,
      'salt': _salt,
      if (acct != null) 'acct': acct,
      'init': true,
      'wk': '2026-12-13',
      'wp': 300,
      'tot': 1200,
      'dirty': dirty,
    };

Future<LeaderboardController> _ctl(FakePlayGames api, {Map<String, Object>? prefs, Map<int, int>? stars}) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = stars ?? <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

/// Aynı kayıtla yeniden açılış (SharedPreferences sıfırlanmadan).
Future<LeaderboardController> _reopen(FakePlayGames api, {Map<int, int>? stars}) async {
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = stars ?? <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

Future<Map<String, dynamic>> _saved() async =>
    jsonDecode((await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!) as Map<String, dynamic>;

/// Sıralama / kimlik / arkadaş çağrılarının toplamı (isAuthenticated "oturum var mı" evet/hayır sayılmaz: kimlik okumaz).
int _lbCalls(FakePlayGames a) =>
    a.playerCalls + a.submitted.length + a.topCalls.length + a.mineCalls + a.friendsTopCalls.length + a.friendsMineCalls + a.signInCalls;

void main() {
  group('seçimden önce hiçbir çağrı yok', () {
    test('sessiz oturum açık: açılış, dönüş, puan, tablo ve arkadaş istekleri → sıfır kimlik/puan/arkadaş çağrısı, kuyruk yok', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.refresh(); // uygulamaya dönüş
      lb.award(17, 0, 3, false);
      lb.award(18, 1, 2, true);
      await lb.flush();
      await lb.loadBoard(LbKind.week);
      await lb.loadFriends(LbKind.week, ask: true);
      await lb.loadFriends(LbKind.all);
      lb.onBackupImported();
      lb.onProgressReset();
      lb.award(19, 0, 3, false);
      lb.markAsked(); // soru göründü, oyuncu kapattı
      await lb.refresh();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(_lbCalls(api), 0);
      expect(lb.joined, isFalse);
      expect(lb.playerName, isNull);
      expect(lb.st.acct, isNull);
      expect(lb.st.dirty, isFalse, reason: 'katılmamış oyuncuda gönderim kuyruğu oluşmaz');
      expect(lb.total, greaterThan(0), reason: 'yerel puan hesabı sürer');
      expect(lb.weekPts, greaterThan(0));
    });

    test('"Hayır, teşekkürler" → sıfır çağrı; ret kaydı (gün + sürüm), bir daha sorulmaz', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      expect(lb.shouldAsk, isTrue);
      lb.markAsked();
      lb.declineAsk();
      await lb.refresh();
      expect(_lbCalls(api), 0);
      final Map<String, dynamic> s = await _saved();
      expect(s['out'], isTrue);
      expect(s['outAt'], '2026-12-15');
      expect(s['outVer'], AppInfo.version);
      expect(s['asked'], isTrue);
      expect((await _reopen(api)).shouldAsk, isFalse);
    });
  });

  group('soru zamanı', () {
    test('seviye bitmeden soru yok; ilk seviye bitince var; katılmış / ret / sorulmuş oyuncuda yok', () async {
      final Map<int, int> stars = <int, int>{};
      final LeaderboardController lb = await _ctl(FakePlayGames(), stars: stars);
      expect(lb.shouldAsk, isFalse);
      stars[1] = 1;
      lb.award(1, 0, 1, false);
      expect(lb.shouldAsk, isTrue);
      lb.markAsked();
      expect(lb.shouldAsk, isFalse);
    });

    test('pencere göründü, oyuncu kapattı ya da uygulama kapandı → onay sayılmaz, optedOut değişmez, bir daha sorulmaz', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      lb.markAsked(); // pencere göründü anda kaydedildi; sonra uygulama kapandı
      final LeaderboardController again = await _reopen(api);
      expect(again.shouldAsk, isFalse);
      expect(again.joined, isFalse);
      expect(again.st.optedOut, isFalse, reason: 'Ayarlar ve Sıralama kartından katılım açık kalır');
      expect(_lbCalls(api), 0);
    });
  });

  group('katıl', () {
    test('hesap hazır → doğrudan katılır (giriş penceresi yok); yerel puanlar gönderilir; katılım günü + sürümü yazılır', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      lb.markAsked();
      expect(await lb.join(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(api.signInCalls, 0);
      expect(api.submitted.map(((String, int) e) => e.$1), containsAll(<String>[kLbTotal, kLbBest]));
      final Map<String, dynamic> s = await _saved();
      expect((s['joined'], s['out'], s['joinedAt'], s['joinedVer']), (true, false, '2026-12-15', AppInfo.version));
      expect(lb.shouldAsk, isFalse);
    });

    test('hesap hazır değil → Play Games girişi; giriş başarısız / iptal → katılım yok, gönderim yok, soru yeniden sorulmaz', () async {
      final FakePlayGames api = FakePlayGames()..signInOk = false;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      lb.markAsked();
      expect(await lb.join(), isFalse);
      expect(api.signInCalls, 1);
      expect(api.playerCalls, 0);
      expect(api.submitted, isEmpty);
      expect(lb.joined, isFalse);
      expect(lb.st.optedOut, isFalse);
      expect(lb.shouldAsk, isFalse);
      lb.declineAsk(); // (başka bir yol) ret kaydı, sonra Ayarlar'dan katılım
      api.signInOk = true;
      expect(await lb.join(), isTrue);
      expect((lb.joined, lb.st.optedOut, lb.st.outAt, lb.st.outVer), (true, false, null, null), reason: 'tercih kaydı tek: katılım');
    });

    test('çevrimdışıyken katıl → puanlar bekler; bağlantı gelince gönderilir', () async {
      final FakePlayGames api = FakePlayGames()
        ..authenticated = true
        ..online = false;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      expect(await lb.join(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(api.submitted, isEmpty);
      expect(lb.st.dirty, isTrue);
      expect(lb.offline, isTrue);
      api.online = true;
      await lb.refresh();
      expect(api.submitted, isNotEmpty);
      expect(lb.st.dirty, isFalse);
    });

    test('ayrılınca bekleyen gönderim kesilir; ret kaydı yazılır', () async {
      final FakePlayGames api = FakePlayGames()
        ..authenticated = true
        ..submitGate = Completer<void>();
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      expect(await lb.join(), isTrue); // gönderim başladı, ilk istekte bekliyor
      await Future<void>.delayed(Duration.zero);
      expect(lbPlan(lb.st, lb.best, _now).length, greaterThanOrEqualTo(2), reason: 'planda birden çok gönderim var');
      lb.leave();
      api.submitGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(api.submitted.length, 1, reason: 'yalnız yolda olan gider; kalanlar kesilir');
      lb.award(17, 0, 3, false);
      await lb.flush();
      expect(api.submitted.length, 1);
      final Map<String, dynamic> s = await _saved();
      expect((s['joined'], s['out'], s['outAt'], s['dirty']), (false, true, '2026-12-15', false));
      expect(lb.shouldAsk, isFalse);
    });

    test('katıldıktan sonra Play Games hesabı değişti → gönderim durur, oyuncuya sorulur', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      api.submitted.clear();
      api.me = const PgPlayer('player-B', 'Başka');
      await lb.refresh();
      lb.award(17, 0, 3, false);
      await lb.flush();
      expect(lb.changedName, 'Başka');
      expect(api.submitted, isEmpty);
      lb.declineChangedAccount();
      expect((lb.joined, lb.st.optedOut, lb.st.outAt), (false, true, '2026-12-15'));
    });
  });

  group('1.4.0 kayıtları', () {
    test('joined=false → kimse eklenmez; soru bir kez sorulur; puanlar ve tuz aynen', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb =
          await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(_lb140())});
      await lb.start();
      expect(lb.joined, isFalse);
      expect((lb.st.optedOut, lb.st.asked), (false, false));
      expect(lb.shouldAsk, isTrue);
      expect((lb.st.salt, lb.st.total, lb.st.weekPts), (_salt, 1200, 300));
      expect(_lbCalls(api), 0);
    });

    test('joined=true aynı hesap → katılım korunur, soru sorulmaz, bekleyen puan gönderilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final String h = lbAccountHash(_salt, 'player-A');
      final LeaderboardController lb =
          await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(_lb140(joined: true, acct: h, dirty: true))});
      await lb.start();
      expect(lb.joined, isTrue);
      expect(lb.shouldAsk, isFalse);
      expect(lb.playerName, 'Oyuncu A');
      expect(api.submitted, isNotEmpty);
      expect(api.signInCalls, 0);
    });

    test('joined=true farklı hesap (ör. yedekten dönüş) → gönderim yok, "Farklı bir Play Games hesabı" sorulur', () async {
      final FakePlayGames api = FakePlayGames()
        ..authenticated = true
        ..me = const PgPlayer('player-B', 'Başka');
      final String h = lbAccountHash(_salt, 'player-A');
      final LeaderboardController lb =
          await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: jsonEncode(_lb140(joined: true, acct: h, dirty: true))});
      await lb.start();
      expect(lb.changedName, 'Başka');
      expect(api.submitted, isEmpty);
      expect(lb.shouldAsk, isFalse);
    });

    test('geliştirme dalının autoShown/autoPend alanları yok sayılır ve kayıttan silinir; yeni alanlar okunur/yazılır', () async {
      final Map<String, Object?> raw = <String, Object?>{
        ..._lb140(),
        'autoShown': true,
        'autoPend': true,
        'asked': true,
        'out': true,
        'outAt': '2026-12-14',
        'outVer': '1.4.1',
        'joinedAt': 'bozuk',
        'joinedVer': 'x.y',
      };
      final LeaderboardController lb = await _ctl(FakePlayGames(), prefs: <String, Object>{SaveStore.lbKey: jsonEncode(raw)});
      expect((lb.st.asked, lb.st.optedOut, lb.st.outAt, lb.st.outVer), (true, true, '2026-12-14', '1.4.1'));
      expect((lb.st.joinedAt, lb.st.joinedVer), (null, null), reason: 'bozuk değer okunmaz');
      final Map<String, dynamic> s = await _saved();
      expect(s.containsKey('autoShown') || s.containsKey('autoPend'), isFalse);
      expect(s['asked'], isTrue);
    });
  });

  group('arkadaşlar (karar 16) Herkes\'i etkilemez', () {
    test('arkadaş izni reddi ve Google ayarlarından geri alınması → Herkes tablosu ve puan gönderimi sürer', () async {
      final FakePlayGames api = FakePlayGames()
        ..authenticated = true
        ..acceptConsent = false;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.join();
      await lb.loadFriends(LbKind.week, ask: true);
      expect(lb.friendsAccess, LbFriendsAccess.denied);
      await lb.loadBoard(LbKind.week);
      expect(lb.boards[LbKind.week], isNotNull);
      // izin verildi, sonra Google ayarlarından geri alındı
      api
        ..acceptConsent = true
        ..friendsGranted = false;
      await lb.loadFriends(LbKind.week, ask: true);
      expect(lb.friendsAccess, LbFriendsAccess.granted);
      api
        ..friendsGranted = false
        ..acceptConsent = false;
      lb.clearFriends();
      await lb.loadFriends(LbKind.all);
      expect(lb.friendBoards[LbKind.all], isNull);
      api.submitted.clear();
      lb.award(17, 0, 3, false);
      await lb.flush();
      expect(api.submitted, isNotEmpty);
      await lb.loadBoard(LbKind.all);
      expect(lb.boards[LbKind.all], isNotNull);
      expect(lb.joined, isTrue);
    });
  });

  group('ekranlar', () {
    Future<(AppController, FakePlayGames)> boot(WidgetTester t,
        {String lang = 'tr', Size size = const Size(390, 844), double scale = 1.0, bool level = true, FakePlayGames? api}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlayGames pg = api ?? (FakePlayGames()..me = PgPlayerName.value);
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = lang;
      if (level) app.save.stars[1] = 3;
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

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    Future<void> tap(WidgetTester t, Finder f) async {
      await t.ensureVisible(f);
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }

    /// Bir seviyeye gidip bitirerek menüye dönüş (oyun ekranı yerine boş rota).
    Future<void> playLevel(WidgetTester t, AppController app) async {
      app.navKey.currentState!.push(fadeRoute<void>(const Scaffold(body: SizedBox.shrink())));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const ValueKey<String>('lb-ask')), findsNothing, reason: 'seviye içinde soru yok');
      app.save.stars[1] = 3;
      app.lb.award(1, 0, 3, false);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey<String>('lb-ask')), findsNothing, reason: 'menü en üstte değilken soru yok');
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }

    Finder k(String s) => find.byKey(ValueKey<String>(s));

    testWidgets('ilk açılış (seviye yok) → soru yok; seviye bitip menüye dönünce bir kez; "Hayır" → bir daha yok, sıfır çağrı', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t, level: false, api: FakePlayGames()..authenticated = true);
      await t.runAsync(() => app.lb.start());
      await t.pump(const Duration(milliseconds: 400));
      expect(k('lb-ask'), findsNothing);
      await playLevel(t, app);
      expect(k('lb-ask'), findsOneWidget);
      expect(app.lb.st.asked, isTrue, reason: 'göründüğü anda kaydedilir');
      await tap(t, k('lb-ask-no'));
      expect(k('lb-ask'), findsNothing);
      expect((app.lb.joined, app.lb.st.optedOut), (false, true));
      await playLevel(t, app);
      expect(k('lb-ask'), findsNothing);
      expect(_lbCalls(pg), 0);
      await end(t);
    });

    testWidgets('"Katıl" (hesap hazır) → giriş penceresi açılmadan katılır, puanlar gönderilir', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t, api: FakePlayGames()..authenticated = true);
      await t.runAsync(() => app.lb.start());
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-ask'), findsOneWidget);
      await tap(t, k('lb-ask-yes'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 300));
      expect(app.lb.joined, isTrue);
      expect(pg.signInCalls, 0);
      expect(pg.submitted, isNotEmpty);
      expect(k('lb-ask'), findsNothing);
      // Ayarlar: katılmış oyuncuya sıralamada görünen ad notu (lbNameNote kalır)
      app.navKey.currentState!.push(fadeRoute<void>(const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 600));
      await t.scrollUntilVisible(k('set-lb-namenote'), 300, scrollable: find.byType(Scrollable).first);
      expect(k('set-lb-namenote'), findsOneWidget);
      await end(t);
    });

    testWidgets('"Katıl" (giriş gerekli) → giriş başarısız → katılım yok, "olmadı" mesajı, soru yeniden çıkmaz', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t, api: FakePlayGames()..signInOk = false);
      await t.pump(const Duration(milliseconds: 600));
      await tap(t, k('lb-ask-yes'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 300));
      expect(pg.signInCalls, 1);
      expect(app.lb.joined, isFalse);
      expect(app.toastText, lookupAppLocalizations(const Locale('tr')).lbJoinFailed);
      expect(pg.submitted, isEmpty);
      await playLevel(t, app);
      expect(k('lb-ask'), findsNothing);
      await end(t);
    });

    testWidgets('dışarı dokunarak kapatma → onay da ret de sayılmaz; bir daha sorulmaz', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-ask'), findsOneWidget);
      await t.tapAt(const Offset(4, 4));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-ask'), findsNothing);
      expect((app.lb.joined, app.lb.st.optedOut, app.lb.st.asked), (false, false, true));
      await playLevel(t, app);
      expect(k('lb-ask'), findsNothing);
      expect(_lbCalls(pg), 0);
      await end(t);
    });

    testWidgets('reklam ekrandayken soru açılmaz; reklam kapanınca açılır', (WidgetTester t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlatform ads = FakePlatform();
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: ads, playGames: FakePlayGames())))!;
      app.save.lang = 'tr';
      ads.onScreen = true;
      ads.onScreenChanged!(true); // geçiş reklamı ekranda (menüye geçilmişken geç belirdi)
      expect(app.mon.adOnScreen, isTrue);
      app.save.stars[1] = 3;
      await t.pumpWidget(AppScope(
        controller: app,
        child: MaterialApp(
          navigatorKey: app.navKey,
          locale: const Locale('tr'),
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
      await t.pump(const Duration(seconds: 2));
      expect(k('lb-ask'), findsNothing);
      expect(app.lb.st.asked, isFalse, reason: 'görmeden "soruldu" kaydedilmez');
      ads.onScreen = false;
      ads.onScreenChanged!(false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(k('lb-ask'), findsOneWidget);
      expect(app.lb.st.asked, isTrue);
      await end(t);
    });

    testWidgets('gizlilik bağlantısı oyun içi gizlilik ekranını açar; dönünce soru açık kalır', (WidgetTester t) async {
      final (AppController app, FakePlayGames _) = await boot(t);
      await t.pump(const Duration(milliseconds: 600));
      await tap(t, k('lb-ask-privacy'));
      expect(find.byType(PrivacyScreen), findsOneWidget);
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(k('lb-ask'), findsOneWidget);
      await end(t);
    });

    // Taşma + eşit düğmeler: 8 dil × 2 ekran × yazı 1.3×, gerçek yazı tipleriyle
    for (final String lang in kLangs) {
      for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
        testWidgets('taşma yok, düğmeler eşit: katılım sorusu — $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3×',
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
          await boot(t, lang: lang, size: sz, scale: 1.3);
          await t.pump(const Duration(milliseconds: 600));
          final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
          expect(k('lb-ask'), findsOneWidget);
          final List<String> bad = <String>[
            ..._textProblems(t, k('lb-ask'), <String>[loc.lbAskTitle, loc.lbAskText, loc.lbAskYes, loc.lbAskNo, loc.privacyTitle]),
          ];
          final Rect yes = t.getRect(k('lb-ask-yes')), no = t.getRect(k('lb-ask-no'));
          if ((yes.width - no.width).abs() > 0.5 || (yes.height - no.height).abs() > 0.5) bad.add('düğmeler eşit değil: $yes / $no');
          if (t.widget<AppButton>(k('lb-ask-yes')).kind != t.widget<AppButton>(k('lb-ask-no')).kind) bad.add('düğme türleri farklı');
          for (final String b in <String>['lb-ask-yes', 'lb-ask-no', 'lb-ask-privacy']) {
            await t.ensureVisible(k(b)); // dar ekranda pencere kendi içinde kayar
            await t.pump(const Duration(milliseconds: 50));
            final Rect r = t.getRect(k(b));
            if (r.height < 48 - 0.5) bad.add('$b dokunma alanı < 48');
            if (r.right > sz.width || r.left < 0) bad.add('$b ekran dışında');
          }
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
