// 1.4.3 sıralama düzeltmesi (DURUM 29 Aralık "Sıralama şikâyeti araştırması"):
//  - Yarış: katılınca / hesap kabul edilince liste gönderim bitmeden yüklenmez; gönderim bitince açık sekme yeniden yüklenir
//  - "Senin sıran" kartı: Play kendi puanını vermezse açıklama (henüz gönderilmedi → Yeniden dene / profil gizli → Nasıl açılır?)
//  - Kendi puanın listedeki (zorla yenilenmiş) satırdan; ikisi farklıysa büyük olan; kendi satırın bir kez görünür
import 'dart:async';

import 'package:arrowtile/core/leaderboard.dart';
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/services/play_games_service.dart';
import 'package:arrowtile/services/save_store.dart';
import 'package:arrowtile/state/app_controller.dart';
import 'package:arrowtile/state/app_scope.dart';
import 'package:arrowtile/state/leaderboard_controller.dart';
import 'package:arrowtile/ui/screens/leaderboard_screen.dart';
import 'package:arrowtile/ui/screens/menu_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

final DateTime _now = DateTime.utc(2026, 12, 8, 12);

/// Olay sırasını kaydeden ve gönderimi tablo yüklemesinden ayrı bozabilen sahte Play Games.
class _Pg extends FakePlayGames {
  final List<String> log = <String>[];
  bool submitFails = false;
  bool mineThrows = false;

  /// doluysa: toplam puan gönderilince Play listesi bu satırı da içerir (oyuncu listeye girer)
  LbRow? rowAfterSubmit;

  @override
  Future<bool> submit(String board, int value) async {
    if (submitGate != null) await submitGate!.future;
    if (submitFails || !online) return false;
    log.add('submit:$board');
    submitted.add((board, value));
    final LbRow? r = rowAfterSubmit;
    if (r != null && board == kLbTotal && !rows.any((LbRow x) => x.name == r.name)) rows = <LbRow>[...rows, r];
    return true;
  }

  @override
  Future<LbMine?> mine(String board, LbSpan span) async {
    if (mineThrows) throw TimeoutException('test');
    return super.mine(board, span);
  }

  @override
  Future<List<LbRow>?> top(String board, LbSpan span, int max) async {
    log.add('top:$board');
    return super.top(board, span, max);
  }
}

Future<LeaderboardController> _ctl(FakePlayGames api) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final SaveStore store = await SaveStore.open();
  final Map<int, int> s = <int, int>{1: 3, 16: 3};
  return LeaderboardController(store: store, api: api, stars: () => s, clock: () => _now);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kendi satırın (lbResolveBoard)', () {
    const List<LbRow> rows = <LbRow>[LbRow(1, 'Birinci', 20000), LbRow(5, 'Oyuncu A', 10900), LbRow(6, 'Altıncı', 9000)];

    test('ad + aynı sıra: kart değeri listeden; önbellekteki değer büyükse o', () {
      LbBoard b = lbResolveBoard(rows, const LbMine(5, 7000), 'Oyuncu A');
      expect(b.meIndex, 1);
      expect(b.mine!.rank, 5);
      expect(b.mine!.value, 10900);
      b = lbResolveBoard(rows, const LbMine(5, 11000), 'Oyuncu A');
      expect(b.mine!.value, 11000);
    });

    test('Play kendi puanını vermezse (mine == null) ama oyuncu listedeyse sıra listeden gelir', () {
      final LbBoard b = lbResolveBoard(rows, null, 'Oyuncu A');
      expect(b.meIndex, 1);
      expect(b.mine!.rank, 5);
      expect(b.mine!.value, 10900);
    });

    test('önbellekteki sıra eski (farklı) ama adla tek eşleşme: oyuncu yine bir kez', () {
      final LbBoard b = lbResolveBoard(rows, const LbMine(9, 5000), 'Oyuncu A');
      expect(b.meIndex, 1);
      expect(b.mine!.rank, 5);
      expect(b.mine!.value, 10900);
    });

    test('aynı adda iki satır: mine ile aynı sıradaki seçilir; sıra tutmazsa kimse işaretlenmez', () {
      const List<LbRow> dup = <LbRow>[LbRow(2, 'Ali', 8000), LbRow(4, 'Ali', 6000)];
      expect(lbResolveBoard(dup, const LbMine(4, 6000), 'Ali').meIndex, 1);
      final LbBoard none = lbResolveBoard(dup, const LbMine(30, 100), 'Ali');
      expect(none.meIndex, isNull);
      expect(none.mine!.rank, 30);
      expect(lbResolveBoard(dup, null, 'Ali').meIndex, isNull);
    });

    test('satırlarda Play kimliği varsa yalnızca kimlikle eşleşir: aynı adlı başka oyuncu "Sen" sayılmaz', () {
      const List<LbRow> withId = <LbRow>[LbRow(1, 'Oyuncu A', 20000, 'stranger'), LbRow(7, 'Oyuncu A', 3000, 'me')];
      final LbBoard b = lbResolveBoard(withId, null, 'Oyuncu A', playerId: 'me');
      expect(b.meIndex, 1);
      expect(b.mine!.rank, 7);
      final LbBoard none = lbResolveBoard(const <LbRow>[LbRow(1, 'Oyuncu A', 20000, 'stranger')], null, 'Oyuncu A', playerId: 'me');
      expect(none.meIndex, isNull);
      expect(none.mine, isNull);
      // kimliği boş gelen satırda (gizlilik) ada bakılır
      expect(lbResolveBoard(const <LbRow>[LbRow(4, 'Oyuncu A', 900)], null, 'Oyuncu A', playerId: 'me').meIndex, 0);
    });

    test('ad listede yok / ad bilinmiyor: mine aynen kalır, satır işaretlenmez', () {
      final LbBoard b = lbResolveBoard(rows, const LbMine(42, 1200), 'Başkası');
      expect(b.meIndex, isNull);
      expect(b.mine!.rank, 42);
      expect(lbResolveBoard(rows, const LbMine(5, 10900), null).meIndex, isNull);
    });
  });

  group('yarış düzeltmesi', () {
    test('katıl → ekran hemen tablo isterse gönderim bitene kadar bekler; liste oyuncuyu içerir', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitGate = Completer<void>()
        ..rowAfterSubmit = const LbRow(3, 'Oyuncu A', 4000);
      final LeaderboardController lb = await _ctl(api);
      expect(await lb.join(), isTrue);
      final Future<void> load = lb.loadBoard(LbKind.all); // ekranın _join'i: katıldıktan hemen sonra
      await Future<void>.delayed(Duration.zero);
      expect(api.log.where((String e) => e.startsWith('top')), isEmpty, reason: 'gönderim bitmeden liste yüklenmemeli');
      api.submitGate!.complete();
      await load;
      await Future<void>.delayed(Duration.zero);
      final int lastSubmit = api.log.lastIndexWhere((String e) => e.startsWith('submit'));
      final int firstTop = api.log.indexWhere((String e) => e.startsWith('top'));
      expect(firstTop, greaterThan(lastSubmit));
      expect(lb.boards[LbKind.all]!.meIndex, isNotNull);
      expect(lb.boards[LbKind.all]!.mine!.rank, 3);
      // aynı sekme için ikinci (eşzamanlı) yükleme yapılmaz
      expect(api.log.where((String e) => e.startsWith('top')).length, 1);
    });

    test('tablo önceden yüklüyse: gönderim bitince tablolar temizlenip açık sekme yeniden yüklenir', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.week);
      expect(lb.boards[LbKind.week]!.meIndex, isNull);
      // farklı hesap → evet, katıl: yeni hesaba gönderilir, sonra liste yenilenir
      api.me = const PgPlayer('player-B', 'Oyuncu B');
      api.rowAfterSubmit = const LbRow(2, 'Oyuncu B', 4000);
      await lb.refresh();
      expect(lb.changedName, 'Oyuncu B');
      final int topsBefore = api.log.where((String e) => e.startsWith('top')).length;
      lb.acceptChangedAccount();
      for (int i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(api.log.where((String e) => e.startsWith('top')).length, greaterThan(topsBefore));
      expect(lb.boards[LbKind.week], isNotNull);
      expect(api.submitted.isNotEmpty, isTrue);
    });

    test('gönderim başarısızsa liste yine yüklenir, kart "gönderilmedi" der; düzelince "profil gizli"', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitFails = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.all);
      expect(lb.sendFailed, isTrue);
      expect(lb.boards[LbKind.all], isNotNull);
      expect(lb.missingReason(LbKind.all), LbMissing.notSent);
      api.submitFails = false;
      await lb.refresh();
      await lb.loadBoard(LbKind.all);
      expect(lb.sendFailed, isFalse);
      expect(lb.missingReason(LbKind.all), LbMissing.hidden);
      api.myRank = const LbMine(8, 4000);
      await lb.loadBoard(LbKind.all);
      expect(lb.missingReason(LbKind.all), LbMissing.none);
    });
  });

  group('denetçi bulguları', () {
    test('eklentinin "puan yok" hatası null sayılır; zaman aşımı / başka hata gerçek hata', () {
      expect(pgIsNoScore(PlatformException(code: 'failed_to_get_score', message: 'Failed to get the score')), isTrue);
      expect(pgIsNoScore(PlatformException(code: 'failed_to_get_score', message: 'Network error')), isFalse);
      expect(pgIsNoScore(PlatformException(code: 'other', message: 'Failed to get the score')), isFalse);
      expect(pgIsNoScore(TimeoutException('t')), isFalse);
    });

    test('gönderim başarısızsa Play eski bir puan gösterse de kart "henüz ulaşmadı" der; kendi puanım hatası bunu bastırmaz', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitFails = true
        ..myRank = const LbMine(9, 100);
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.all);
      expect(lb.missingReason(LbKind.all), LbMissing.notSent);
      api
        ..myRank = null
        ..mineThrows = true;
      await lb.loadBoard(LbKind.level); // haftalık puan 0 olduğundan en yüksek seviye görünümü
      expect(lb.boards[LbKind.level]!.mineFailed, isTrue);
      expect(lb.missingReason(LbKind.level), LbMissing.notSent);
    });

    test('ekran kapanınca (viewKind = null) başarılı gönderim sonrası tablo istenmez', () async {
      final _Pg api = _Pg()..authenticated = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.all);
      lb.viewKind = null;
      final int tops = api.log.where((String e) => e.startsWith('top')).length;
      lb.award(17, 0, 3, false);
      await lb.flush();
      for (int i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(api.log.where((String e) => e.startsWith('top')).length, tops);
    });

    test('Yeniden dene / uygulamaya dönüş: başarılı gönderimden sonra açık sekme de yenilenir (yalnız katılmada değil)', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitFails = true
        ..rowAfterSubmit = const LbRow(3, 'Oyuncu A', 4000, 'player-A');
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.all);
      expect(lb.missingReason(LbKind.all), LbMissing.notSent);
      api.submitFails = false;
      await lb.refresh(); // uygulamaya dönüş / Yeniden dene
      for (int i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(lb.boards[LbKind.all]!.meIndex, isNotNull, reason: 'gönderimden önce yüklenen eski tablo kalmamalı');
      expect(lb.missingReason(LbKind.all), LbMissing.none);
    });

    test('kendi puanım sorusu hata verirse (zaman aşımı) "profil gizli" denmez', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..mineThrows = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.loadBoard(LbKind.all);
      expect(lb.boards[LbKind.all]!.mineFailed, isTrue);
      expect(lb.missingReason(LbKind.all), LbMissing.none);
    });

    test('gönderim hatası işareti: gönderilecek şey kalmayınca ve ayrılınca sıfırlanır', () async {
      final _Pg api = _Pg()
        ..authenticated = true
        ..submitFails = true;
      final LeaderboardController lb = await _ctl(api);
      await lb.join();
      await lb.flush();
      expect(lb.sendFailed, isTrue);
      lb.st
        ..dirty = false
        ..dirtyWeek = null;
      await lb.flush();
      expect(lb.sendFailed, isFalse);
      lb.st.dirty = true;
      await lb.flush();
      expect(lb.sendFailed, isTrue);
      lb.leave();
      expect(lb.sendFailed, isFalse);
    });
  });

  group('ekran', () {
    Future<(AppController, _Pg)> boot(WidgetTester t, _Pg pg) async {
      t.view.physicalSize = const Size(412, 915);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final AppController app = (await t.runAsync(() => AppController.create(adsPlatform: FakePlatform(), playGames: pg)))!;
      app.save.lang = 'tr';
      await t.pumpWidget(
        AppScope(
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
        ),
      );
      await t.pump(const Duration(milliseconds: 400));
      app.lb.award(16, 0, 3, false); // yerelde puan olsun (katılmadan önce: gönderilmez)
      expect(app.lb.total, greaterThan(0));
      await t.runAsync(() => app.lb.join());
      app.navKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const LeaderboardScreen()));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      return (app, pg);
    }

    Future<void> end(WidgetTester t) async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    }

    Finder k(String s) => find.byKey(ValueKey<String>(s));
    final AppLocalizations tr = lookupAppLocalizations(const Locale('tr'));

    testWidgets('Play sıra vermiyor, gönderim başarılı → "profil gizli" açıklaması + Nasıl açılır? penceresi', (WidgetTester t) async {
      await boot(t, _Pg()..authenticated = true);
      expect(k('lb-me'), findsOneWidget);
      expect(find.text('–'), findsOneWidget);
      expect(k('lb-why-hidden'), findsOneWidget);
      expect(find.text(tr.lbHiddenText), findsOneWidget);
      expect(k('lb-why-notsent'), findsNothing);
      await t.tap(k('lb-why-how'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(k('lb-visible-sheet'), findsOneWidget);
      expect(find.text(tr.lbVisibleText), findsOneWidget);
      await end(t);
    });

    testWidgets('gönderim başarısız → kartta "henüz ulaşmadı" + Yeniden dene; düzelince kalkar', (WidgetTester t) async {
      final _Pg pg = _Pg()
        ..authenticated = true
        ..submitFails = true;
      final (AppController app, _) = await boot(t, pg);
      expect(app.lb.sendFailed, isTrue);
      expect(k('lb-why-notsent'), findsOneWidget);
      expect(find.text(tr.lbNotSentText), findsOneWidget);
      pg
        ..submitFails = false
        ..myRank = const LbMine(9, 4000);
      await t.tap(k('lb-why-retry'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(app.lb.sendFailed, isFalse);
      expect(k('lb-why-notsent'), findsNothing);
      expect(find.text('#9'), findsOneWidget);
      await end(t);
    });

    testWidgets('önbellekteki kendi puanın eski: kart listedeki değeri gösterir, kendi satırın bir kez, ayraç yok', (WidgetTester t) async {
      final _Pg pg = _Pg()
        ..authenticated = true
        ..myRank = const LbMine(5, 5000)
        ..rows = const <LbRow>[LbRow(1, 'Birinci', 20000), LbRow(5, 'Oyuncu A', 10900)];
      await boot(t, pg);
      expect(k('lb-row-me'), findsOneWidget);
      expect(k('lb-gap'), findsNothing);
      expect(find.text('Oyuncu A'), findsNothing); // satırda "Sen (Oyuncu A)" yazar
      expect(find.text('#5'), findsOneWidget);
      expect(find.text(tr.lbPts(lbFmt(10900, 'tr'))), findsNWidgets(2)); // kart + kendi satırın
      expect(find.text(tr.lbPts(lbFmt(5000, 'tr'))), findsNothing);
      expect(k('lb-why-hidden'), findsNothing);
      await end(t);
    });
  });
}
