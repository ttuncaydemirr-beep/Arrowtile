// 1.4.1 (docs/42 karar 16): Sıralamada Herkes / Arkadaşlar + sıralama adı.
//  - Grup seçimi hatırlanır (kayıtta yalnız 'fr' görünüm ayarı); eski kayıt → Herkes
//  - Google onay penceresi YALNIZCA "Arkadaşlarımı Göster" / yeniden dene ile: sekme, ekrana giriş, açılış, otomatik katılım açmaz
//  - İzin ver / reddet / yeniden dene; boş arkadaş listesi (davet); çevrimdışı (önbellek yok); katılmamış ve ayrılmış oyuncu;
//    AB/AEA (gizlilik durumu required → katılma kartı)
//  - Aynı anda iki arkadaş yüklemesi (iki onay isteği) olmaz
//  - Arkadaş verisi hiçbir kayda / önbelleğe yazılmaz; ekrandan çıkınca bellekten silinir
//  - Ayarlar: "Sıralamadaki adını değiştir" penceresi (giriş yapılmamışken de)
//  - Taşma: 8 dil × 320x568 / 360x640 × yazı 1.3× (seçici, izin kartı, ret kartı, boş kart, ad penceresi; ar RTL)
import 'dart:async';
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
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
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

final DateTime _now = DateTime.utc(2026, 12, 15, 12);
const String _friendName = 'Arkadaş Bir';

Future<LeaderboardController> _ctl(FakePlayGames api, {Map<String, Object>? prefs}) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

Future<LeaderboardController> _joined(FakePlayGames api, {Map<String, Object>? prefs}) async {
  api.authenticated = true;
  final LeaderboardController lb = await _ctl(api, prefs: prefs);
  await lb.start();
  expect(await lb.join(), isTrue);
  return lb;
}

/// Kayıttaki her şey (tüm SharedPreferences değerleri) tek metin olarak.
Future<String> _allPrefs() async {
  final SharedPreferences p = await SharedPreferences.getInstance();
  return <String>[for (final String k in p.getKeys()) '$k=${p.get(k)}'].join('\n');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('arkadaş izni ve yükleme (denetleyici)', () {
    test('Google onay isteği hatası tanınır; başka hatalar ret sayılmaz', () {
      expect(lbIsFriendsConsentError('failed_to_load_leaderboard_scores', '26703: Consent required'), isTrue);
      expect(lbIsFriendsConsentError('failed_to_load_leaderboard_scores', '7: Network error'), isFalse);
      expect(lbIsFriendsConsentError('failed_to_load_leaderboard_scores', null), isFalse);
      expect(lbIsFriendsConsentError('failed_to_get_score', '26703'), isFalse);
    });

    test('eski kayıt (fr yok) → Herkes; seçim kayda yazılır ve yeniden açılışta hatırlanır', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      expect(lb.group, LbGroup.everyone);
      expect(LbState.fromJson(<String, Object?>{'v': 1, 'salt': '0123456789abcdef0123456789abcdef'}, () => 'x').friendsTab, isFalse);
      lb.setGroup(LbGroup.friends);
      final String raw = (await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!;
      expect((jsonDecode(raw) as Map<String, dynamic>)['fr'], isTrue);
      final LeaderboardController again = await _ctl(api, prefs: <String, Object>{SaveStore.lbKey: raw});
      expect(again.group, LbGroup.friends);
      expect(api.friendsTopCalls, isEmpty, reason: 'grup seçimi yükleme başlatmaz');
    });

    test('Arkadaşlar hatırlanmışken açılış, ekrana giriş ve katılım onay penceresini açmaz', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      lb.setGroup(LbGroup.friends);
      await lb.start();
      expect(await lb.join(), isTrue); // katılım (soru penceresindeki "Katıl" ile aynı yol)
      expect(lb.joined, isTrue);
      await lb.loadFriends(LbKind.week); // ekrana giriş / sekme: ask yok
      await lb.loadFriends(LbKind.level);
      expect(api.consentDialogs, 0);
      expect(api.friendsTopCalls, isEmpty);
      expect(lb.friendsAccess, LbFriendsAccess.unknown);
    });

    test('izin ver: düğme → onay penceresi bir kez, tablo + kendi sıran; sonraki görünümler pencere açmadan yüklenir', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _joined(api);
      await lb.loadFriends(LbKind.week, ask: true);
      expect(api.consentDialogs, 1);
      expect(lb.friendsAccess, LbFriendsAccess.granted);
      expect(lb.friendBoards[LbKind.week]!.rows.first.name, _friendName);
      expect(lb.friendBoards[LbKind.week]!.mine!.rank, 2);
      await lb.loadFriends(LbKind.level); // izin bu açılışta verildi → ask gerekmez
      expect(lb.friendBoards[LbKind.level], isNotNull);
      expect(api.consentDialogs, 1);
      expect(api.friendsTopCalls, <String>[kLbWeekly, kLbBest]);
    });

    test('reddet → ret durumu (kaydedilmez), tablo yok; yeniden dene → izin → tablo', () async {
      final FakePlayGames api = FakePlayGames()..acceptConsent = false;
      final LeaderboardController lb = await _joined(api);
      await lb.loadFriends(LbKind.week, ask: true);
      expect(lb.friendsAccess, LbFriendsAccess.denied);
      expect(lb.friendBoards, isEmpty);
      expect(lb.group, LbGroup.everyone, reason: 'seçici kendiliğinden değişmez (burada hiç seçilmedi)');
      expect(await _allPrefs(), isNot(contains('denied')));
      await lb.loadFriends(LbKind.all); // sekme değişimi: retten sonra pencere yeniden açılmaz
      expect(api.consentDialogs, 1);
      api.acceptConsent = true;
      await lb.loadFriends(LbKind.week, ask: true); // "Yeniden dene"
      expect(api.consentDialogs, 2);
      expect(lb.friendsAccess, LbFriendsAccess.granted);
      expect(lb.friendBoards[LbKind.week], isNotNull);
    });

    test('çevrimdışı → çevrimdışı durumu, arkadaş tablosu önbellekten gösterilmez', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _joined(api);
      await lb.loadFriends(LbKind.week, ask: true);
      expect(lb.friendBoards[LbKind.week], isNotNull);
      api.online = false;
      await lb.loadFriends(LbKind.week);
      expect(lb.friendsOffline, isTrue);
      expect(lb.friendBoards, isEmpty);
      expect(lb.friendsAccess, LbFriendsAccess.granted);
    });

    test('katılmamış oyuncu: yükleme ve onay penceresi yok; ayrılan oyuncuda tablo silinir, izin yeniden sorulur', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController fresh = await _ctl(api);
      await fresh.start();
      await fresh.loadFriends(LbKind.week, ask: true);
      expect(api.friendsTopCalls, isEmpty);

      final LeaderboardController lb = await _joined(FakePlayGames());
      final FakePlayGames api2 = lb.api as FakePlayGames;
      await lb.loadFriends(LbKind.week, ask: true);
      lb.leave();
      expect(lb.friendBoards, isEmpty);
      expect(lb.friendsAccess, LbFriendsAccess.unknown);
      await lb.loadFriends(LbKind.week, ask: true);
      expect(api2.friendsTopCalls, hasLength(1));
    });

    test('yükleme sürerken başka görünüm istenirse sırayla yüklenir: aynı anda iki onay isteği olmaz', () async {
      final FakePlayGames api = FakePlayGames()..friendsGate = Completer<void>();
      final LeaderboardController lb = await _joined(api);
      final Future<void> first = lb.loadFriends(LbKind.week, ask: true);
      await Future<void>.delayed(Duration.zero);
      expect(lb.friendsBusy, isTrue);
      await lb.loadFriends(LbKind.level, ask: true); // onay penceresi açıkken ikinci istek
      expect(api.friendsTopCalls, hasLength(1));
      api.friendsGate!.complete();
      await first;
      expect(api.consentDialogs, 1);
      expect(api.friendsTopCalls, <String>[kLbWeekly, kLbBest]);
      expect(lb.friendBoards.keys, containsAll(<LbKind>[LbKind.week, LbKind.level]));
    });

    test('ekrandan çıkarken süren yükleme bitince tablo bellekte KALMAZ (izin sonucu bu açılış için not edilir)', () async {
      final FakePlayGames api = FakePlayGames()..friendsGate = Completer<void>();
      final LeaderboardController lb = await _joined(api);
      final Future<void> f = lb.loadFriends(LbKind.week, ask: true);
      await Future<void>.delayed(Duration.zero);
      lb.clearFriends(); // ekran kapandı
      api.friendsGate!.complete();
      await f;
      expect(lb.friendBoards, isEmpty);
      expect(lb.friendsAccess, LbFriendsAccess.granted);
      api.online = false;
      await lb.loadFriends(LbKind.week); // çevrimdışı dönüş: eski tablo yok, çevrimdışı durumu
      expect(lb.friendBoards, isEmpty);
      expect(lb.friendsOffline, isTrue);
    });

    test('izin beklenirken ekrandan çıkıp yeniden girilirse izin gelince yeni ekranın tablosu yüklenir (takılı kalmaz)', () async {
      final FakePlayGames api = FakePlayGames()..friendsGate = Completer<void>();
      final LeaderboardController lb = await _joined(api);
      final Future<void> f = lb.loadFriends(LbKind.week, ask: true);
      await Future<void>.delayed(Duration.zero);
      lb.clearFriends(); // ekran kapandı
      await lb.loadFriends(LbKind.week); // ekran yeniden açıldı: sıraya alınır
      api.friendsGate!.complete();
      await f;
      expect(lb.friendsBusy, isFalse);
      expect(lb.friendBoards[LbKind.week], isNotNull);
      expect(api.consentDialogs, 1);
    });

    test('izin beklenirken başka sekme seçilirse izin gelince o da yüklenir; retten sonra yüklenmez (pencere yok)', () async {
      final FakePlayGames api = FakePlayGames()..friendsGate = Completer<void>();
      final LeaderboardController lb = await _joined(api);
      final Future<void> f = lb.loadFriends(LbKind.week, ask: true);
      await Future<void>.delayed(Duration.zero);
      await lb.loadFriends(LbKind.all); // ask yok, izin henüz bilinmiyor
      api.friendsGate!.complete();
      await f;
      expect(lb.friendBoards.keys, containsAll(<LbKind>[LbKind.week, LbKind.all]));
      expect(api.consentDialogs, 1);

      final FakePlayGames api2 = FakePlayGames()
        ..acceptConsent = false
        ..friendsGate = Completer<void>();
      final LeaderboardController lb2 = await _joined(api2);
      final Future<void> g = lb2.loadFriends(LbKind.week, ask: true);
      await Future<void>.delayed(Duration.zero);
      await lb2.loadFriends(LbKind.all);
      api2.friendsGate!.complete();
      await g;
      expect(api2.friendsTopCalls, hasLength(1));
      expect(lb2.friendsAccess, LbFriendsAccess.denied);
    });

    test('arkadaş verisi hiçbir kayda yazılmaz; clearFriends bellekten siler; puan gelince tablo eskir', () async {
      // ayırt edici değerler: rastgele hesap özetinde (hex) rastlantıyla geçmesinler diye sayı JSON değeri olarak aranır
      final FakePlayGames api = FakePlayGames()..friendRows = const <LbRow>[LbRow(1, _friendName, 7777123), LbRow(2, 'Oyuncu A', 5000)];
      final LeaderboardController lb = await _joined(api);
      await lb.loadFriends(LbKind.week, ask: true);
      lb.setGroup(LbGroup.friends);
      lb.award(1, 0, 3, false);
      expect(lb.friendBoards, isEmpty, reason: 'yeni puandan sonra eski arkadaş tablosu gösterilmez');
      await lb.loadFriends(LbKind.week);
      expect(lb.friendBoards, isNotEmpty);
      final String all = await _allPrefs();
      expect(all, isNot(contains(_friendName)));
      final Map<String, dynamic> saved =
          jsonDecode((await SharedPreferences.getInstance()).getString(SaveStore.lbKey)!) as Map<String, dynamic>;
      expect(saved.values, isNot(contains(7777123)));
      expect(saved.keys.toSet().difference(<String>{'v', 'joined', 'salt', 'acct', 'init', 'wk', 'wp', 'tot', 'dirty', 'dwk', 'out', 'outAt', 'outVer', 'asked', 'joinedAt', 'joinedVer', 'fr'}),
          isEmpty);
      lb.clearFriends();
      expect(lb.friendBoards, isEmpty);
    });
  });

  group('ekranlar', () {
    Future<(AppController, FakePlayGames)> boot(WidgetTester t,
        {FakePlayGames? api, String lang = 'tr', Size size = const Size(412, 915), double scale = 1.0, Widget home = const MenuScreen()}) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlayGames pg = api ?? FakePlayGames();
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
          home: home,
        ),
      ));
      await t.pump(const Duration(milliseconds: 400));
      return (app, pg);
    }

    Future<void> join(WidgetTester t, AppController app, FakePlayGames pg) async {
      pg.authenticated = true;
      await t.runAsync(() async {
        await app.lb.refresh();
        await app.lb.join();
      });
      await t.pump();
    }

    Future<void> openLb(WidgetTester t, AppController app) async {
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pump(const Duration(milliseconds: 100));
    }

    Future<void> tapRun(WidgetTester t, Finder f) async {
      await t.ensureVisible(f);
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(f);
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 100));
    }

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    Finder k(String s) => find.byKey(ValueKey<String>(s));

    testWidgets('seçici en üstte; Arkadaşlar → önce bizim kart (pencere yok); düğme → onay → tablo + not; çıkınca silinir',
        (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await join(t, app, pg);
      await openLb(t, app);
      expect(k('lbg-all'), findsOneWidget);
      expect(k('lbg-friends'), findsOneWidget);
      expect(t.getRect(k('lbg-all')).top, lessThan(t.getRect(k('lbt-points')).top));
      expect(find.text('Birinci'), findsOneWidget); // Herkes (varsayılan)
      await tapRun(t, k('lbg-friends'));
      expect(k('lb-friends-ask'), findsOneWidget);
      expect(pg.consentDialogs, 0);
      expect(pg.friendsTopCalls, isEmpty);
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(pg.consentDialogs, 1);
      expect(find.text(_friendName), findsOneWidget);
      expect(k('lb-row-me'), findsOneWidget);
      expect(k('lb-friends-note'), findsOneWidget);
      await tapRun(t, k('lbt-level')); // izin verildi: pencere açmadan yüklenir
      expect(pg.friendsTopCalls, <String>[kLbWeekly, kLbBest]);
      expect(pg.consentDialogs, 1);
      await tapRun(t, k('lbg-all'));
      expect(find.text('Birinci'), findsOneWidget);
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(app.lb.friendBoards, isEmpty);
      expect(app.lb.group, LbGroup.everyone);
      await end(t);
    });

    testWidgets('ret → ret kartı + yeniden dene; seçici Arkadaşlar\'da kalır; yeniden dene → tablo', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t, api: FakePlayGames()..acceptConsent = false);
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(k('lb-friends-denied'), findsOneWidget);
      expect(app.lb.group, LbGroup.friends);
      pg.acceptConsent = true;
      await tapRun(t, k('lb-friends-retry'));
      expect(find.text(_friendName), findsOneWidget);
      await end(t);
    });

    testWidgets('kendi sıra sorgusu düşerse kendi satırın Play Games adıyla tanınır; yalnız sen varsan boş kart', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t,
          api: FakePlayGames()
            ..friendRows = const <LbRow>[LbRow(1, 'Oyuncu A', 5000)]
            ..friendsMyRank = null);
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(k('lb-row-me'), findsOneWidget);
      expect(k('lb-friends-empty'), findsOneWidget);
      await end(t);
    });

    testWidgets('Arkadaşlar\'dan önbellekteki Herkes\'e dönülünce gönderim sonrası tablo yeniden yüklenir', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      await tapRun(t, k('lbt-level'));
      await tapRun(t, k('lbt-points'));
      expect(app.lb.viewKind, isNull);
      await tapRun(t, k('lbg-all'));
      expect(app.lb.viewKind, LbKind.week);
      app.lb.award(40, 0, 3, false); // tablolar silinir, gönderim başlar
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(app.lb.boards[LbKind.week], isNotNull);
      expect(find.text('Birinci'), findsOneWidget);
      await end(t);
    });

    testWidgets('aynı adlı arkadaş "Sen" sayılmaz (Play kimliği farklı)', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t,
          api: FakePlayGames()
            ..friendRows = const <LbRow>[LbRow(1, 'Oyuncu A', 5000, 'baska-kimlik')]
            ..friendsMyRank = null);
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(k('lb-row-me'), findsNothing);
      expect(k('lb-friends-empty'), findsNothing);
      await end(t);
    });

    testWidgets('boş arkadaş listesi → boş kart + davet düğmesi', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) =
          await boot(t, api: FakePlayGames()..friendRows = const <LbRow>[LbRow(1, 'Oyuncu A', 5000)]..friendsMyRank = const LbMine(1, 5000));
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(k('lb-friends-empty'), findsOneWidget);
      expect(k('lb-friends-invite'), findsOneWidget);
      expect(k('lb-invite'), findsNothing, reason: 'davet düğmesi iki kez görünmez');
      await tapRun(t, k('lb-friends-invite'));
      expect(k('invite-sheet'), findsOneWidget);
      await end(t);
    });

    testWidgets('Arkadaşlar çevrimdışı → çevrimdışı kartı (eski tablo yok); yeniden dene → tablo', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await join(t, app, pg);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      await tapRun(t, k('lb-friends-ask-btn'));
      expect(find.text(_friendName), findsOneWidget);
      pg.online = false;
      await tapRun(t, k('lbs-all'));
      expect(k('lb-offline-card'), findsOneWidget);
      expect(find.text(_friendName), findsNothing);
      pg.online = true;
      await tapRun(t, k('lb-retry'));
      expect(find.text(_friendName), findsOneWidget);
      await end(t);
    });

    testWidgets('katılmamış ve ayrılmış oyuncu Arkadaşlar\'da katılma kartını görür; pencere yok', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await openLb(t, app);
      await tapRun(t, k('lbg-friends'));
      expect(k('lb-join-card'), findsOneWidget);
      app.navKey.currentState!.pop();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await join(t, app, pg);
      app.lb.leave();
      await openLb(t, app);
      expect(app.lb.group, LbGroup.friends);
      expect(k('lb-join-card'), findsOneWidget);
      expect(pg.friendsTopCalls, isEmpty);
      await end(t);
    });

    testWidgets('sessiz Google oturumu katılım sayılmaz → Arkadaşlar\'da katılma kartı, pencere yok', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t, api: FakePlayGames()..authenticated = true);
      await t.runAsync(() async {
        await app.lb.start();
        await Future<void>.delayed(const Duration(milliseconds: 10));
      });
      app.lb.setGroup(LbGroup.friends);
      await openLb(t, app);
      expect(app.lb.joined, isFalse);
      expect(k('lb-join-card'), findsOneWidget);
      expect(pg.consentDialogs, 0);
      await end(t);
    });

    testWidgets('Arkadaşlar hatırlanmış: ekran açılınca yalnız bizim kart, yükleme/pencere yok', (WidgetTester t) async {
      final (AppController app, FakePlayGames pg) = await boot(t);
      await join(t, app, pg);
      app.lb.setGroup(LbGroup.friends);
      await openLb(t, app);
      expect(k('lb-friends-ask'), findsOneWidget);
      expect(pg.friendsTopCalls, isEmpty);
      expect(pg.consentDialogs, 0);
      await end(t);
    });

    testWidgets('Ayarlar: "Sıralamadaki adını değiştir" giriş yapılmamışken de var; pencere metni + Tamam', (WidgetTester t) async {
      final (AppController app, _) = await boot(t, home: const SettingsScreen());
      expect(app.lb.joined, isFalse);
      final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));
      await t.scrollUntilVisible(k('set-lb-name'), 200, scrollable: find.byType(Scrollable).first);
      await tapRun(t, k('set-lb-name'));
      expect(k('lb-name-sheet'), findsOneWidget);
      expect(find.text(tr.lbNameChangeText), findsOneWidget);
      expect(find.descendant(of: k('lb-name-sheet'), matching: find.text(tr.lbNameChange)), findsOneWidget);
      await tapRun(t, k('lb-name-ok'));
      expect(k('lb-name-sheet'), findsNothing);
      await end(t);
    });

    // Taşma: seçici + izin kartı, ret kartı, boş kart, ad penceresi — 8 dil × 2 ekran × yazı 1.3×, gerçek yazı tipleri (ar RTL)
    for (final String lang in kLangs) {
      for (final Size sz in <Size>[const Size(320, 568), const Size(360, 640)]) {
        testWidgets('taşma yok: Herkes/Arkadaşlar seçici, izin/ret/boş kartları, ad penceresi — $lang ${sz.width.toInt()}x${sz.height.toInt()} yazı 1.3×',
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
          final FakePlayGames pg = FakePlayGames()
            ..acceptConsent = false
            ..friendRows = const <LbRow>[LbRow(1, 'Oyuncu A', 5000)]
            ..friendsMyRank = const LbMine(1, 5000);
          final (AppController app, _) = await boot(t, api: pg, lang: lang, size: sz, scale: 1.3);
          final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
          final List<String> bad = <String>[];
          void inScreen(String key) {
            final Rect r = t.getRect(k(key));
            if (r.left < -0.5 || r.right > sz.width + 0.5) bad.add('$key ekrandan taşıyor');
          }

          void tall(String key) {
            if (t.getRect(k(key)).height < 48 - 0.5) bad.add('$key dokunma alanı < 48');
          }

          await join(t, app, pg);
          await openLb(t, app);
          await tapRun(t, k('lbg-friends'));
          bad.addAll(_textProblems(t, k('lbg-all'), <String>[loc.lbScopeAll]));
          bad.addAll(_textProblems(t, k('lbg-friends'), <String>[loc.lbScopeFriends]));
          tall('lbg-all');
          tall('lbg-friends');
          bad.addAll(_textProblems(t, k('lb-friends-ask'), <String>[loc.lbFriendsAskText, loc.lbFriendsAskBtn]));
          inScreen('lb-friends-ask');
          tall('lb-friends-ask-btn');
          await tapRun(t, k('lb-friends-ask-btn'));
          bad.addAll(_textProblems(t, k('lb-friends-denied'), <String>[loc.lbFriendsDenied, loc.lbRetry]));
          inScreen('lb-friends-denied');
          pg.acceptConsent = true;
          await tapRun(t, k('lb-friends-retry'));
          await t.scrollUntilVisible(k('lb-friends-empty'), 120, scrollable: find.descendant(of: k('lb-list'), matching: find.byType(Scrollable)).first);
          await t.pump(const Duration(milliseconds: 100));
          bad.addAll(_textProblems(t, k('lb-friends-empty'), <String>[loc.lbFriendsEmpty, loc.invBtn]));
          inScreen('lb-friends-empty');
          tall('lb-friends-invite');
          await t.scrollUntilVisible(k('lb-friends-note'), 120, scrollable: find.descendant(of: k('lb-list'), matching: find.byType(Scrollable)).first);
          await t.pump(const Duration(milliseconds: 100));
          bad.addAll(_textProblems(t, k('lb-friends-note'), <String>[loc.lbFriendsNote]));
          app.navKey.currentState!.pop();
          await t.pump(const Duration(milliseconds: 600));
          app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
          await t.pump();
          await t.pump(const Duration(milliseconds: 600));
          await t.scrollUntilVisible(k('set-lb-name'), 200, scrollable: find.byType(Scrollable).first);
          await t.pump(const Duration(milliseconds: 100));
          bad.addAll(_textProblems(t, k('set-lb-name'), <String>[loc.lbNameChange]));
          inScreen('set-lb-name');
          tall('set-lb-name');
          await tapRun(t, k('set-lb-name'));
          bad.addAll(_textProblems(t, k('lb-name-sheet'), <String>[loc.lbNameChange, loc.lbNameChangeText, loc.commonOk]));
          await t.ensureVisible(k('lb-name-ok'));
          await t.pump(const Duration(milliseconds: 100));
          inScreen('lb-name-ok');
          tall('lb-name-ok');
          FlutterError.onError = prev;
          expect(bad, isEmpty, reason: bad.join('\n'));
          expect(overflow, isEmpty, reason: overflow.join('\n'));
          await end(t);
        });
      }
    }
  });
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
