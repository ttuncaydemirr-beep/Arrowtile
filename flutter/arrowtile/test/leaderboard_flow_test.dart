// Faz B (1.4.0, docs/31): sıralama denetleyicisi (sahte Play Games), eski kayıt güvenliği ve ekranlar.
//  - Katılmamış oyuncu: ad/kimlik okunmaz (player() çağrılmaz), puan gönderilmez (karar 10)
//  - Katıl → giriş + puanlar gönderilir; internetsiz kuyruk sonra gönderilir; farklı hesapta gönderim durur ve sorulur (karar 13)
//  - Sıralamadan ayrıl (karar 12); ilerlemeyi sıfırla / yedek içe aktarma
//  - Eski kayıt: ana kayıt biçimi değişmez, yıldızlar ve ilerleme asla sıfırlanmaz
//  - Menü düğmeleri, Ayarlar bölümü, Sıralama ekranı durumları, davet mesajı
import 'dart:async';
import 'dart:convert';

import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:arrowtile/ui/invite.dart';
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:arrowtile/ui/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _now = DateTime.utc(2026, 12, 8, 12); // Salı; hafta 2026-12-06

Future<LeaderboardController> _ctl(FakePlayGames api, {Map<String, Object>? prefs, Map<int, int>? stars, DateTime Function()? clock}) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = stars ?? <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: clock ?? () => _now);
}

Map<String, dynamic> _savedLb(SharedPreferences p) => jsonDecode(p.getString(SaveStore.lbKey)!) as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('denetleyici', () {
    test('katılmamış: yalnızca "hazır mı?" sorulur; oyuncu okunmaz, puan gönderilmez, tablo yüklenmez', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      lb.award(16, 0, 3, false);
      await lb.flush();
      await lb.loadBoard(LbKind.week);
      await lb.refresh();
      expect(api.authCalls, greaterThan(0));
      expect(api.playerCalls, 0, reason: 'katılmamış oyuncunun adı/kimliği okunmamalı (karar 10)');
      expect(api.submitted, isEmpty);
      expect(api.topCalls, isEmpty);
      expect(lb.ready, isTrue);
    });

    test('ilk açılış: geçmiş toplam yıldızlardan; yerel durum ayrı anahtarda, kimlik saklanmaz', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      expect(lb.total, 1200);
      expect(lb.weekPts, 0);
      expect(lb.best, 16);
      final SharedPreferences p = await SharedPreferences.getInstance();
      final Map<String, dynamic> j = _savedLb(p);
      expect(j['joined'], false);
      expect(j.containsKey('acct'), isFalse);
      expect(p.getString(SaveStore.key), isNull, reason: 'sıralama ana kayda yazmaz');
    });

    test('katıl (oturum kapalı) → giriş penceresi, sonra üç tabloya gönderim; kayıtta yalnızca özet', () async {
      final FakePlayGames api = FakePlayGames();
      final LeaderboardController lb = await _ctl(api);
      lb.award(16, 1, 3, false); // +600 bu hafta (katılmadan önce)
      expect(await lb.join(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(api.signInCalls, 1);
      expect(lb.playerName, 'Oyuncu A');
      expect(api.submitted, <(String, int)>[(kLbWeekly, 600), (kLbTotal, 1800), (kLbBest, 16)]);
      final SharedPreferences p = await SharedPreferences.getInstance();
      final String raw = p.getString(SaveStore.lbKey)!;
      expect(raw.contains('player-A'), isFalse, reason: 'oyuncu kimliği kayda yazılmaz');
      expect(raw.contains('Oyuncu A'), isFalse, reason: 'oyuncu adı kayda yazılmaz');
      expect(_savedLb(p)['acct'], lbAccountHash(_savedLb(p)['salt'] as String, 'player-A'));
      expect(_savedLb(p)['dirty'], false);
    });

    test('giriş reddedilirse katılım olmaz, gönderim olmaz', () async {
      final FakePlayGames api = FakePlayGames()..signInOk = false;
      final LeaderboardController lb = await _ctl(api);
      expect(await lb.join(), isFalse);
      expect(lb.joined, isFalse);
      expect(api.playerCalls, 0);
      expect(api.submitted, isEmpty);
    });

    test('internet yokken puan kuyrukta kalır; dönünce gönderilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      api.submitted.clear();
      api.online = false;
      expect(lb.award(6, 0, 2, false), 300);
      await Future<void>.delayed(Duration.zero);
      expect(lb.offline, isTrue);
      expect(lb.st.dirty, isTrue);
      api.online = true;
      await lb.refresh();
      expect(lb.offline, isFalse);
      expect(api.submitted, <(String, int)>[(kLbWeekly, 300), (kLbTotal, 1500), (kLbBest, 16)]);
      expect(lb.st.dirty, isFalse);
    });

    test('kuyruk hafta geçtikten sonra gönderilirse haftalık puan atlanır', () async {
      DateTime t = _now;
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api, clock: () => t);
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      api
        ..submitted.clear()
        ..online = false;
      lb.award(6, 0, 2, false);
      await Future<void>.delayed(Duration.zero);
      t = DateTime.utc(2026, 12, 14, 9); // yeni hafta
      api.online = true;
      await lb.refresh();
      expect(api.submitted.map(((String, int) e) => e.$1), <String>[kLbTotal, kLbBest]);
      expect(lb.weekPts, 0);
    });

    test('aynı hesapla yeniden açılış: hesap doğrulanır, bekleyen gönderilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController first = await _ctl(api);
      await first.join();
      await Future<void>.delayed(Duration.zero);
      final SharedPreferences p = await SharedPreferences.getInstance();
      final Map<String, Object> saved = <String, Object>{SaveStore.lbKey: p.getString(SaveStore.lbKey)!};
      final FakePlayGames api2 = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api2, prefs: saved);
      lb.award(11, 0, 1, false);
      await Future<void>.delayed(Duration.zero);
      expect(api2.submitted, isEmpty, reason: 'hesap bu oturumda doğrulanmadan gönderilmez');
      await lb.start();
      expect(lb.playerName, 'Oyuncu A');
      expect(lb.changedName, isNull);
      expect(api2.submitted.map(((String, int) e) => e.$1), contains(kLbTotal));
    });

    test('gönderim sürerken yeni puan gelirse kaybolmaz: ilk gönderim bitince yeni toplam da gönderilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      api.submitted.clear();
      api.submitGate = Completer<void>();
      lb.award(11, 0, 3, false); // gönderim başlar, kapıda bekler
      await Future<void>.delayed(Duration.zero);
      final int totalBefore = lb.total;
      lb.award(12, 0, 3, false); // gönderim sürerken yeni puan
      final int totalAfter = lb.total;
      expect(totalAfter, greaterThan(totalBefore));
      api.submitGate!.complete();
      for (int i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      final List<int> totals = <int>[for (final (String, int) e in api.submitted) if (e.$1 == kLbTotal) e.$2];
      expect(totals.last, totalAfter, reason: 'son toplam Play Games’e gitmeli');
      expect(_savedLb(await SharedPreferences.getInstance())['dirty'], isFalse);
    });

    test('oturum içinde Play Games hesabı değişirse: uygulamaya dönüşte fark edilir, gönderim durur, sorulur', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      expect(lb.playerName, 'Oyuncu A');
      api.me = const PgPlayer('player-B', 'Oyuncu B');
      api.submitted.clear();
      await lb.refresh(); // uygulamaya dönüş
      expect(lb.changedName, 'Oyuncu B');
      expect(lb.playerName, isNull);
      lb.award(11, 0, 3, false);
      await Future<void>.delayed(Duration.zero);
      expect(api.submitted, isEmpty, reason: 'kuyruk sorulmadan yeni hesaba gitmemeli (karar 13)');
    });

    test('hesap okunamazsa (player() boş döner) doğrulanmamış sayılır: gönderim durur', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.start();
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      expect(lb.playerName, 'Oyuncu A');
      api.me = null; // hata / zaman aşımı
      api.submitted.clear();
      await lb.refresh();
      expect(lb.playerName, isNull);
      lb.award(11, 0, 3, false);
      await Future<void>.delayed(Duration.zero);
      expect(api.submitted, isEmpty, reason: 'hesap doğrulanmadan gönderilmemeli (karar 13)');
      api.me = const PgPlayer('player-A', 'Oyuncu A');
      await lb.refresh();
      expect(lb.playerName, 'Oyuncu A');
      expect(api.submitted, isNotEmpty, reason: 'hesap yeniden doğrulanınca bekleyen gönderilir');
    });

    test('yedek kodu gönderim sürerken içe aktarılırsa yeni toplam da gönderilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final Map<int, int> stars = <int, int>{1: 3, 16: 3};
      final LeaderboardController lb = await _ctl(api, stars: stars);
      await lb.start();
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      api.submitted.clear();
      api.submitGate = Completer<void>();
      lb.award(11, 0, 3, false); // gönderim başlar, kapıda bekler
      await Future<void>.delayed(Duration.zero);
      stars.addAll(<int, int>{20: 3, 30: 3, 40: 3});
      lb.onBackupImported();
      final int total = lb.total;
      api.submitGate!.complete();
      for (int i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      final List<int> totals = <int>[for (final (String, int) e in api.submitted) if (e.$1 == kLbTotal) e.$2];
      expect(totals.last, total);
    });

    for (final bool accept in <bool>[true, false]) {
      test('farklı Play Games hesabı: gönderim durur, sorulur → ${accept ? "evet, katıl" : "şimdi değil"}', () async {
        final FakePlayGames api = FakePlayGames()..authenticated = true;
        final LeaderboardController first = await _ctl(api);
        await first.join();
        await Future<void>.delayed(Duration.zero);
        final SharedPreferences p = await SharedPreferences.getInstance();
        final Map<String, Object> saved = <String, Object>{SaveStore.lbKey: p.getString(SaveStore.lbKey)!};
        final FakePlayGames api2 = FakePlayGames()
          ..authenticated = true
          ..me = const PgPlayer('player-B', 'Oyuncu B');
        final LeaderboardController lb = await _ctl(api2, prefs: saved);
        lb.award(11, 0, 1, false);
        await lb.start();
        expect(lb.changedName, 'Oyuncu B');
        expect(api2.submitted, isEmpty);
        await lb.loadBoard(LbKind.week);
        expect(api2.topCalls, isEmpty);
        if (accept) {
          lb.acceptChangedAccount();
          await Future<void>.delayed(Duration.zero);
          expect(lb.joined, isTrue);
          expect(lb.playerName, 'Oyuncu B');
          expect(api2.submitted, isNotEmpty);
        } else {
          lb.declineChangedAccount();
          await lb.flush();
          expect(lb.joined, isFalse);
          expect(await lb.join(), isFalse, reason: '1.4.5: aynı farklı hesapla yeniden denerse yine sorulur');
          expect(lb.changedName, 'Oyuncu B');
          expect(api2.submitted, isEmpty, reason: 'kuyruk başka hesaba gönderilmez');
        }
        expect(lb.total, 1200 + 200, reason: 'yerel puan korunur');
      });
    }

    test('sıralamadan ayrıl: gönderim durur, yerel puanlar korunur, yeniden katılınabilir', () async {
      final FakePlayGames api = FakePlayGames()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await Future<void>.delayed(Duration.zero);
      lb.leave();
      api.submitted.clear();
      lb.award(16, 0, 3, false);
      await lb.flush();
      expect(api.submitted, isEmpty);
      expect(lb.joined, isFalse);
      expect(lb.total, 2100);
      expect(await lb.join(), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(api.submitted.map(((String, int) e) => e.$1), contains(kLbTotal));
    });

    test('tablo: ilk 20 + kendi sıran; hata → çevrimdışı', () async {
      final FakePlayGames api = FakePlayGames()
        ..authenticated = true
        ..myRank = const LbMine(42, 1200);
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.level);
      expect(api.topCalls.last, kLbBest);
      expect(lb.boards[LbKind.level]!.rows.length, 2);
      expect(lb.boards[LbKind.level]!.mine!.rank, 42);
      api.online = false;
      await lb.loadBoard(LbKind.week);
      expect(lb.offline, isTrue);
      expect(lb.boards[LbKind.week], isNull);
    });
  });

  group('uygulama (eski kayıt güvenliği)', () {
    Map<String, Object> oldPrefs() => <String, Object>{
      SaveStore.key: jsonEncode(<String, dynamic>{
        'lang': 'tr',
        'coins': 321,
        'stars': <String, int>{for (int i = 1; i <= 20; i++) '$i': 2},
        'unlocked': 21,
      }),
    };

    test('1.3.0 kaydıyla açılış: yıldız, kilit, jeton aynı; ana kayıt biçimi aynı; toplam puan yıldızlardan', () async {
      SharedPreferences.setMockInitialValues(oldPrefs());
      final AppController app = await AppController.create(adsPlatform: FakePlatform(), playGames: FakePlayGames());
      expect(app.save.unlocked, 21);
      expect(app.save.coins, 321);
      for (int i = 1; i <= 20; i++) {
        expect(app.save.stars[i], 2, reason: 'seviye $i');
      }
      final int expectTotal = <int>[for (int i = 1; i <= 20; i++) lbPoints(i, 2)].fold(0, (int a, int b) => a + b);
      expect(app.lb.total, expectTotal);
      app.commit();
      final SharedPreferences p = await SharedPreferences.getInstance();
      final Map<String, dynamic> main = jsonDecode(p.getString(SaveStore.key)!) as Map<String, dynamic>;
      for (final String k in main.keys) {
        expect(k.startsWith('lb') || k == 'joined' || k == 'salt', isFalse, reason: 'ana kayda sıralama alanı eklenmemeli: $k');
      }
      expect(app.exportBackupCode(), isNotEmpty);
      app.dispose();
    });

    test('seviye sonu puanı: ilk bitiriş tam, tekrar oynamada fark, günlük bulmaca puan vermez; yıldızlar düşmez', () async {
      SharedPreferences.setMockInitialValues(oldPrefs());
      final AppController app = await AppController.create(adsPlatform: FakePlatform(), playGames: FakePlayGames());
      final int before = app.lb.total;
      app.finishLevel(21, 3, false);
      expect(app.lastLbPts, 300);
      app.finishLevel(16, 3, false); // 2 → 3 yıldız: aşırı zor farkı 300
      expect(app.lastLbPts, 300);
      app.finishLevel(16, 1, false); // daha az yıldız: puan yok, yıldız 3 kalır
      expect(app.lastLbPts, 0);
      expect(app.save.stars[16], 3);
      app.finishLevel(6, 3, true); // rahat: (450-300)/2
      expect(app.lastLbPts, 75);
      expect(app.lb.total, before + 675);
      expect(app.lb.weekPts, 675);
      final int t = app.lb.total;
      app.finishDaily(app.today(), 3);
      expect(app.lb.total, t);
      app.dispose();
    });

    test('yedek kodu: dışa aktar → sıfırla (puan 0) → içe aktar (toplam yıldızlardan geri gelir)', () async {
      SharedPreferences.setMockInitialValues(oldPrefs());
      final AppController app = await AppController.create(adsPlatform: FakePlatform(), playGames: FakePlayGames());
      final int total = app.lb.total;
      final String code = app.exportBackupCode();
      app.resetAll();
      expect(app.lb.total, 0);
      expect(app.lb.weekPts, 0);
      expect(app.importBackup(code), isTrue);
      expect(app.lb.total, total);
      expect(app.save.stars[20], 2);
      app.dispose();
    });
  });

  group('ekranlar', () {
    Future<(AppController, FakePlayGames)> boot(
      WidgetTester t,
      Widget home, {
      FakePlayGames? api,
      String lang = 'tr',
      Size size = const Size(412, 915),
      double scale = 1.0,
    }) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final FakePlayGames pg = api ?? FakePlayGames();
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = lang;
      await t.pumpWidget(
        AppScope(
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
            home: home,
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 400));
      return (app, pg);
    }

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    Finder k(String s) => find.byKey(ValueKey<String>(s));

    testWidgets('menü: Sıralama ve Davet et düğmeleri; Sıralama ekranı açılır (katılma kartı)', (WidgetTester t) async {
      await boot(t, const MenuScreen());
      expect(k('menu-lb'), findsOneWidget);
      expect(k('menu-invite'), findsOneWidget);
      await t.tap(k('menu-lb'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(LeaderboardScreen), findsOneWidget);
      expect(k('lb-join-card'), findsOneWidget);
      await end(t);
    });

    testWidgets('menü: Davet et → önizleme, WhatsApp ve diğer seçenekler', (WidgetTester t) async {
      await boot(t, const MenuScreen());
      await t.tap(k('menu-invite'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('invite-sheet'), findsOneWidget);
      expect(k('inv-wa'), findsOneWidget);
      expect(k('inv-other'), findsOneWidget);
      expect(find.textContaining(kStoreUrl), findsOneWidget);
      await end(t);
    });

    testWidgets('Sıralama: katıl → tablo, kendi satırın vurgulu, ilk 20 dışında boşluk + kendi satırın', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..myRank = const LbMine(57, 1200);
      final (AppController app, _) = await boot(t, const LeaderboardScreen(), api: pg);
      await t.pump(const Duration(milliseconds: 100));
      expect(k('lb-join-card'), findsOneWidget);
      expect(pg.playerCalls, 0);
      await t.tap(k('lb-join'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.joined, isTrue);
      expect(k('lbt-points'), findsOneWidget);
      expect(k('lb-me'), findsOneWidget);
      expect(k('lb-gap'), findsOneWidget);
      expect(k('lb-row-me'), findsOneWidget);
      expect(find.text('Birinci'), findsOneWidget);
      await t.tap(k('lbt-level'));
      await t.pump(const Duration(milliseconds: 300));
      expect(pg.topCalls, contains(kLbBest));
      await end(t);
    });

    testWidgets('Sıralama: internet yok → çevrimdışı kartı, yerel puan; yeniden dene', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..authenticated = true;
      final (AppController app, _) = await boot(t, const MenuScreen(), api: pg);
      await t.runAsync(() => app.lb.join());
      pg.online = false;
      app.lb.boards.clear();
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-offline-card'), findsOneWidget);
      pg.online = true;
      await t.tap(k('lb-retry'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(k('lb-offline-card'), findsNothing);
      expect(k('lb-me'), findsOneWidget);
      await end(t);
    });

    testWidgets('Sıralama: katılırken düğmede "işlem sürüyor" göstergesi; bitince kalkar', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..signInGate = Completer<void>();
      final (AppController app, _) = await boot(t, const LeaderboardScreen(), api: pg);
      expect(k('busy-spinner'), findsNothing);
      await t.tap(k('lb-join'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(app.lb.busy, isTrue);
      expect(k('busy-spinner'), findsOneWidget);
      pg.signInGate!.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.joined, isTrue);
      expect(k('busy-spinner'), findsNothing);
      await end(t);
    });

    testWidgets('azaltılmış harekette katıl düğmesinde dönmeyen kum saati', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..signInGate = Completer<void>();
      final (AppController app, _) = await boot(t, const MediaQuery(data: MediaQueryData(disableAnimations: true), child: LeaderboardScreen()), api: pg);
      await t.tap(k('lb-join'));
      await t.pump();
      expect(app.lb.busy, isTrue);
      expect(find.descendant(of: k('busy-spinner'), matching: find.byIcon(Icons.hourglass_top)), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      pg.signInGate!.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await end(t);
    });

    testWidgets('Sıralama: önbellekteki tablo + internet yok → "son bilinen tablo" notu; satır tek parça okunur; ayraç okunmaz; uzun sırada rozet genişler',
        (WidgetTester t) async {
      final SemanticsHandle sem = t.ensureSemantics();
      final FakePlayGames pg = FakePlayGames()
        ..authenticated = true
        ..myRank = const LbMine(123456, 1200);
      final (AppController app, _) = await boot(t, const MenuScreen(), api: pg);
      await t.runAsync(() => app.lb.join());
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-offline-note'), findsNothing);
      expect(find.bySemanticsLabel('1. sıra, Birinci, 9.000 Puan'), findsOneWidget);
      expect(find.bySemanticsLabel('⋯'), findsNothing);
      expect(k('lb-gap'), findsOneWidget);
      final double small = t.getSize(find.descendant(of: find.bySemanticsLabel('1. sıra, Birinci, 9.000 Puan'), matching: k('lb-rank'))).width;
      final double big = t.getSize(find.descendant(of: k('lb-row-me'), matching: k('lb-rank'))).width;
      expect(small, 34);
      expect(big, greaterThan(34));
      pg.online = false;
      await t.runAsync(() => app.lb.loadBoard(LbKind.week));
      await t.pump();
      expect(app.lb.offline, isTrue);
      expect(k('lb-offline-card'), findsNothing);
      expect(k('lb-offline-note'), findsOneWidget);
      expect(find.text('Çevrimdışı, son bilinen tablo'), findsOneWidget);
      expect(find.text('Birinci'), findsOneWidget);
      sem.dispose();
      await end(t);
    });

    testWidgets('Sıralama: giriş olmazsa (iptal / hizmet yok) sakin mesaj gösterilir, katılım olmaz', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..signInOk = false;
      final (AppController app, _) = await boot(t, const LeaderboardScreen(), api: pg);
      await t.tap(k('lb-join'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(app.lb.joined, isFalse);
      expect(app.toastText, lookupAppLocalizations(const Locale('tr')).lbJoinFailed);
      await end(t);
    });

    testWidgets('Sıralama: aynı sırada başka oyuncu varsa onun satırı "Sen" diye işaretlenmez', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()
        ..authenticated = true
        ..myRank = const LbMine(2, 1200); // tabloda 2. sırada "İkinci" 8000 var
      final (AppController app, _) = await boot(t, const MenuScreen(), api: pg);
      await t.runAsync(() => app.lb.join());
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('İkinci'), findsOneWidget);
      expect(k('lb-row-me'), findsOneWidget);
      await end(t);
    });

    testWidgets('Ayarlar: katılmış ama hesap doğrulanmamışken "giriş yapılmadı" demez', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..authenticated = true;
      final (AppController app, _) = await boot(t, const SettingsScreen(), api: pg);
      await t.runAsync(() => app.lb.join());
      pg.me = null;
      await t.runAsync(() => app.lb.refresh());
      await t.pump();
      final AppLocalizations loc = lookupAppLocalizations(const Locale('tr'));
      await t.scrollUntilVisible(k('set-lb-status'), 300, scrollable: find.byType(Scrollable).first);
      expect(t.widget<Text>(k('set-lb-status')).data, isNot(loc.lbSignedOut));
      expect(t.widget<Text>(k('set-lb-status')).data, loc.commonLoading);
      await end(t);
    });

    testWidgets('Ayarlar: katıl → "Sıralamadan ayrıl" (onay) + yönetim notu; ayrılınca katıl düğmesi geri gelir; "Çıkış yap" yok', (WidgetTester t) async {
      final FakePlayGames pg = FakePlayGames()..authenticated = true;
      final (AppController app, _) = await boot(t, const SettingsScreen(), api: pg);
      await t.runAsync(() => app.lb.start());
      await t.pump();
      await t.scrollUntilVisible(k('set-invite'), 200, scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(k('set-lb-join'));
      await t.pump(const Duration(milliseconds: 300));
      expect(k('set-invite'), findsOneWidget);
      expect(k('set-lb-leave'), findsNothing);
      await t.tap(k('set-lb-join'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.joined, isTrue);
      expect(k('set-lb-leave'), findsOneWidget);
      expect(k('set-lb-manage'), findsOneWidget);
      final AppLocalizations loc = lookupAppLocalizations(const Locale('tr'));
      expect(find.text(loc.lbSignedAs('Oyuncu A')), findsOneWidget);
      await t.ensureVisible(k('set-lb-leave'));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(k('set-lb-leave'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-leave-sheet'), findsOneWidget);
      await t.tap(k('lb-leave-yes'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(app.lb.joined, isFalse);
      expect(k('set-lb-join'), findsOneWidget);
      expect(find.text(loc.lbSignedOut), findsOneWidget);
      await end(t);
    });

    testWidgets('davet mesajı: seviye yazar; hiç seviye yoksa genel mesaj', (WidgetTester t) async {
      final (AppController app, _) = await boot(t, const MenuScreen());
      final AppLocalizations loc = lookupAppLocalizations(const Locale('tr'));
      expect(inviteMessage(loc, app), '${loc.invMessageNew}\n$kStoreUrl');
      app.finishLevel(1, 3, false);
      expect(inviteMessage(loc, app), '${loc.invMessage(lbFmt(app.save.unlocked, 'tr'))}\n$kStoreUrl');
      await end(t);
    });

    for (final String lang in kLangs) {
      testWidgets('taşma yok: Sıralama tablosu $lang 320x568 yazı 1.3×', (WidgetTester t) async {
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
          ..authenticated = true
          ..myRank = const LbMine(123456, 4999999)
          ..rows = <LbRow>[for (int i = 1; i <= 20; i++) LbRow(i, 'Çok uzun bir oyuncu adı numara $i', 199999999 - i)];
        final (AppController app, _) = await boot(t, const MenuScreen(), api: pg, lang: lang, size: const Size(320, 568), scale: 1.3);
        await t.runAsync(() => app.lb.join());
        app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
        for (final String tab in <String>['lbt-points', 'lbt-level']) {
          await t.tap(k(tab));
          await t.pump(const Duration(milliseconds: 300));
          for (int i = 0; i < 8; i++) {
            await t.drag(k('lb-list'), const Offset(0, -400), warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 100));
          }
          for (int i = 0; i < 8; i++) {
            await t.drag(k('lb-list'), const Offset(0, 400), warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 100));
          }
        }
        await end(t);
        // önce hata yakalayıcıyı geri koy, sonra karşılaştır (yoksa test çerçevesi kapanırken takılır)
        FlutterError.onError = prev;
        expect(overflow, isEmpty, reason: overflow.join('\n'));
      });
    }
  });
}
