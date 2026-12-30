// Arrowtile — leaderboard_screen.dart: Faz B (1.4.0) Sıralama ekranı (docs/31 §3, kararlar 3, 10–13).
// Hâller: katılmamış (katılma kartı; sessiz giriş varsa "Sıralamaya katıl", yoksa "Google Play Games ile giriş yap") · internet yok
// (yerel puanlar + Yeniden dene) · tablo (Puan: Bu hafta / Tüm zamanlar; En yüksek seviye). Banner YOK (reklam kuralları değişmez).
// 1.4.1 karar 16 (docs/42): en üstte Herkes / Arkadaşlar seçici. Arkadaşlar: izin bilinmiyorsa bizim kart (Google onay penceresi
// YALNIZCA "Arkadaşlarımı göster"e basınca), ret → yeniden dene, boş → davet, çevrimdışı → çevrimdışı kartı (arkadaş tablosu
// önbelleğe alınmaz). Arkadaş verisi yalnız bu ekran açıkken bellekte durur; ekrandan çıkınca silinir.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/leaderboard.dart';
import '../../core/ads_rules.dart' show AdScreen;
import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_lookup.dart' show diffName;
import '../../services/play_games_service.dart' show LbRow, LbMine;
import '../../state/app_controller.dart';
import '../../state/app_scope.dart';
import '../../state/leaderboard_controller.dart';
import '../ad_banner.dart';
import '../invite.dart';
import '../tokens.dart';
import '../widgets.dart';

/// Haftalık geri sayım metni (karar 11).
String weekResetText(AppLocalizations loc, DateTime now) {
  final WeekCountdown c = lbWeekCountdown(now);
  if (c.d != null) return loc.lbWeekReset('${c.d}', '${c.h}');
  if (c.h != null) return loc.lbWeekResetSoon('${c.h}', '${c.m}');
  return loc.lbWeekResetMin('${c.m}');
}

/// "Farklı bir Play Games hesabı" penceresi (karar 13). Sıralama ekranı ve Ayarlar kullanır.
Future<void> askChangedAccount(BuildContext context) async {
  final AppController app = AppScope.read(context);
  final LeaderboardController lb = app.lb;
  final String? name = lb.changedName;
  if (name == null) return;
  final AppLocalizations loc = locOf(context);
  bool decided = false;
  await showSheet<void>(
    context,
    dismissible: false,
    builder: (BuildContext ctx) {
      return Column(
        key: const ValueKey<String>('lb-account-changed'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          sheetTitle(ctx, loc.lbAccountChangedTitle),
          sheetText(ctx, loc.lbAccountChangedText(name)),
          actionsColumn(<Widget>[
            AppButton(
              loc.lbAccountChangedYes,
              key: const ValueKey<String>('lb-acct-yes'),
              kind: BtnKind.primary,
              onTap: () {
                decided = true;
                Navigator.of(ctx).pop();
                lb.acceptChangedAccount();
                app.toast(loc.lbJoinedToast);
              },
            ),
            AppButton(
              loc.lbJoinLater,
              key: const ValueKey<String>('lb-acct-no'),
              onTap: () {
                decided = true;
                Navigator.of(ctx).pop();
                lb.declineChangedAccount();
              },
            ),
          ]),
        ],
      );
    },
  );
  if (!decided) lb.declineChangedAccount();
}

/// "Sıralamaya katıl" akışı (Sıralama ekranı ve Ayarlar): gerekirse Play Games girişi, farklı hesapta karar 13 penceresi.
Future<bool> joinLeaderboard(BuildContext context) async {
  final AppController app = AppScope.read(context);
  final AppLocalizations loc = locOf(context);
  final bool ok = await app.lb.join();
  if (!context.mounted) return ok;
  if (app.lb.changedName != null) {
    await askChangedAccount(context);
    return app.lb.st.joined;
  }
  // giriş olmadı (iptal, Google Play hizmetleri yok, bağlantı yok): sessiz kalma, sakin bir mesaj göster
  app.toast(ok ? loc.lbJoinedToast : loc.lbJoinFailed);
  return ok;
}

/// "Sıralamadan ayrıl" onay penceresi (karar 12). Gönderilmiş puanlar Play Games'te kalır.
Future<void> confirmLeave(BuildContext context) {
  final AppController app = AppScope.read(context);
  final AppLocalizations loc = locOf(context);
  return showSheet<void>(
    context,
    builder: (BuildContext ctx) {
      return Column(
        key: const ValueKey<String>('lb-leave-sheet'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          sheetTitle(ctx, loc.lbLeaveTitle),
          sheetText(ctx, loc.lbLeaveText),
          actionsColumn(<Widget>[
            AppButton(
              loc.lbLeaveConfirm,
              key: const ValueKey<String>('lb-leave-yes'),
              kind: BtnKind.danger,
              onTap: () {
                Navigator.of(ctx).pop();
                app.lb.leave();
                app.toast(loc.lbLeftToast);
              },
            ),
            AppButton(loc.commonCancel, key: const ValueKey<String>('lb-leave-no'), onTap: () => Navigator.of(ctx).pop()),
          ]),
        ],
      );
    },
  );
}

/// 1.4.3: "Play Games profilini herkese aç" penceresi (kartta "Nasıl açılır?"). Yalnızca yol tarifi; uygulama ayar değiştirmez.
Future<void> openHowVisible(BuildContext context) {
  final AppLocalizations loc = locOf(context);
  return showSheet<void>(
    context,
    builder: (BuildContext ctx) {
      return Column(
        key: const ValueKey<String>('lb-visible-sheet'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          sheetTitle(ctx, loc.lbVisibleTitle),
          sheetText(ctx, loc.lbVisibleText),
          actionsColumn(<Widget>[AppButton(loc.commonClose, onTap: () => Navigator.of(ctx).pop())]),
        ],
      );
    },
  );
}

/// "Puan nasıl hesaplanır?" penceresi.
Future<void> openHowPoints(BuildContext context) {
  final AppLocalizations loc = locOf(context);
  return showSheet<void>(
    context,
    builder: (BuildContext ctx) {
      final Palette pal = Palette.of(ctx);
      return Column(
        key: const ValueKey<String>('lb-how-sheet'),
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          sheetTitle(ctx, loc.lbHowTitle),
          sheetText(ctx, loc.lbHowText),
          for (final String t in const <String>['easy', 'medium', 'hard', 'extreme'])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      diffName(loc, t),
                      style: TextStyle(color: pal.inkC, fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(loc.lbPerStar(lbFmt(kLbBase[t]!, loc.localeName)), style: TextStyle(color: pal.inkSoftC, fontSize: 16)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          for (final String b in <String>[loc.lbHowReplay, loc.lbHowRelaxed, loc.lbHowDaily])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('•  ', style: TextStyle(color: pal.inkSoftC, fontSize: 15)),
                  Expanded(
                    child: Text(b, style: TextStyle(color: pal.inkSoftC, fontSize: 15)),
                  ),
                ],
              ),
            ),
          actionsColumn(<Widget>[AppButton(loc.commonClose, onTap: () => Navigator.of(ctx).pop())]),
        ],
      );
    },
  );
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});
  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String _tab = 'points'; // points | level
  String _span = 'week'; // week | all
  Timer? _tick;
  LeaderboardController? _lb; // dispose'da arkadaş tablolarını silmek için

  LbKind get _kind => _tab == 'level' ? LbKind.level : (_span == 'week' ? LbKind.week : LbKind.all);

  @override
  void initState() {
    super.initState();
    // geri sayım dakikada bir yenilenir
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_enter()));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lb = AppScope.read(context).lb;
  }

  @override
  void dispose() {
    _tick?.cancel();
    _lb?.clearFriends(); // karar 16c: arkadaş listesi ekran dışında tutulmaz
    // 1.4.3: ekran kapalıyken başarılı gönderim sonrası tablo yeniden istenmesin
    _lb?.viewKind = null;
    super.dispose();
  }

  /// Seçili grupta görünümü yükler. Arkadaşlar'da onay penceresi açmaz (yalnız bu açılışta izin verildiyse yükler).
  void _loadCurrent(LeaderboardController lb) {
    if (lb.group == LbGroup.friends) {
      if (lb.friendBoards[_kind] == null) unawaited(lb.loadFriends(_kind));
    } else {
      unawaited(lb.loadBoard(_kind));
    }
  }

  /// "Arkadaşlarımı göster" / ret ve çevrimdışı kartlarındaki "Yeniden dene": oyuncunun bastığı düğme → onay penceresi açılabilir.
  Future<void> _askFriends() async {
    final AppController app = AppScope.read(context);
    app.sfx.button();
    final LeaderboardController lb = app.lb;
    if (!lb.ready) await lb.refresh();
    if (mounted) await lb.loadFriends(_kind, ask: true);
  }

  void _pickGroup(LbGroup g) {
    final AppController app = AppScope.read(context);
    app.sfx.button();
    app.lb.setGroup(g);
    // gönderim sonrası yalnız açık Herkes tablosu kendiliğinden yenilenir (önbellekten dönülürse de)
    app.lb.viewKind = g == LbGroup.everyone ? _kind : null;
    if (g == LbGroup.everyone && app.lb.boards[_kind] != null) return;
    _loadCurrent(app.lb);
  }

  Future<void> _enter() async {
    if (!mounted) return;
    final LeaderboardController lb = AppScope.read(context).lb;
    await lb.refresh();
    if (!mounted) return;
    if (lb.changedName != null) await askChangedAccount(context);
    if (!mounted) return;
    _loadCurrent(lb);
  }

  Future<void> _join() async {
    final AppController app = AppScope.read(context);
    await joinLeaderboard(context);
    if (mounted) _loadCurrent(app.lb);
  }

  Future<void> _retry() async {
    final LeaderboardController lb = AppScope.read(context).lb;
    if (lb.group == LbGroup.friends) return _askFriends();
    await lb.refresh();
    if (!mounted) return;
    if (lb.changedName != null) await askChangedAccount(context); // 1.4.5: ekran açıkken hesap değiştiyse burada sorulur
    if (mounted) unawaited(lb.loadBoard(_kind));
  }

  void _select({String? tab, String? span}) {
    final AppController app = AppScope.read(context);
    app.sfx.button();
    setState(() {
      if (tab != null) _tab = tab;
      if (span != null) _span = span;
    });
    if (app.lb.group == LbGroup.friends) {
      app.lb.viewKind = null; // gönderim sonrası yalnız Herkes tablosu kendiliğinden yenilenir
      _loadCurrent(app.lb);
      return;
    }
    app.lb.viewKind = _kind;
    if (app.lb.boards[_kind] == null) unawaited(app.lb.loadBoard(_kind));
  }

  @override
  Widget build(BuildContext context) {
    final AppController app = AppScope.of(context);
    final AppLocalizations loc = locOf(context);
    return ScreenScaffold(
      child: Column(
        children: <Widget>[
          ScreenBar(title: loc.lbTitle, onBack: () => Navigator.of(context).maybePop()),
          Expanded(
            child: ListenableBuilder(
              listenable: app.lb,
              builder: (BuildContext c, Widget? _) =>
                  ListView(key: const ValueKey<String>('lb-list'), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: _body(c, app, loc)),
            ),
          ),
          // 1.4.0 banner (menü/harita kurallarıyla aynı): en altta sabit 56 dp yer + üstte 16 dp boşluk; reklamsızda / kapalıysa yer yok
          const AdBannerSlot(screen: AdScreen.leaderboard),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, AppController app, AppLocalizations loc) {
    final LeaderboardController lb = app.lb;
    final Widget group = _groupSeg(context, lb, loc);
    // katılmamış / ayrılmış oyuncu iki grupta da bugünkü katılma kartını görür (karar 16a)
    if (!lb.joined || !lb.ready) return <Widget>[group, _joinCard(context, lb, loc), ..._footer(context, loc)];
    if (lb.group == LbGroup.friends) return <Widget>[group, ..._friendsBody(context, app, lb, loc)];
    if (lb.offline && lb.boards[_kind] == null) return <Widget>[group, _offlineCard(context, lb, loc), ..._footer(context, loc)];
    return <Widget>[group, ..._tabs(context, loc), ..._board(context, app, lb, loc, lb.boards[_kind]), ..._footer(context, loc)];
  }

  Widget _groupSeg(BuildContext context, LeaderboardController lb, AppLocalizations loc) => _seg(
    Palette.of(context),
    <(String, String, Key)>[
      ('everyone', loc.lbScopeAll, const ValueKey<String>('lbg-all')),
      ('friends', loc.lbScopeFriends, const ValueKey<String>('lbg-friends')),
    ],
    lb.group == LbGroup.friends ? 'friends' : 'everyone',
    (String g) => _pickGroup(g == 'friends' ? LbGroup.friends : LbGroup.everyone),
  );

  /// Arkadaşlar grubu (karar 16b): izin kartı / ret / çevrimdışı / yükleniyor / tablo (+ boşsa davet) + alt not.
  List<Widget> _friendsBody(BuildContext context, AppController app, LeaderboardController lb, AppLocalizations loc) {
    final LbBoard? b = lb.friendBoards[_kind];
    if (b == null) {
      if (lb.friendsAccess != LbFriendsAccess.granted) {
        // izin bilinmiyor / reddedildi: önce bizim kart; Google penceresi yalnız bu düğmeyle (yükleme sürerken düğme bekler)
        if (lb.friendsOffline && !lb.friendsBusy) return <Widget>[_offlineCard(context, lb, loc), ..._footer(context, loc)];
        final bool denied = lb.friendsAccess == LbFriendsAccess.denied;
        return <Widget>[_friendsCard(context, lb, loc, denied), ..._footer(context, loc)];
      }
      if (lb.friendsOffline && !lb.friendsBusy) return <Widget>[_offlineCard(context, lb, loc), ..._footer(context, loc)];
    }
    final List<Widget> board = _board(context, app, lb, loc, b, friends: true);
    final bool empty = b != null && b.rows.length <= (b.meIndex == null ? 0 : 1);
    return <Widget>[
      ..._tabs(context, loc),
      ...board,
      if (empty) _friendsEmptyCard(context, loc),
      if (b != null)
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Text(
            loc.lbFriendsNote,
            key: const ValueKey<String>('lb-friends-note'),
            textAlign: TextAlign.center,
            style: TextStyle(color: Palette.of(context).inkSoftC, fontSize: 14),
          ),
        ),
      ..._footer(context, loc, invite: !empty),
    ];
  }

  Widget _friendsCard(BuildContext context, LeaderboardController lb, AppLocalizations loc, bool denied) {
    final Palette pal = Palette.of(context);
    return _card(
      context,
      key: ValueKey<String>(denied ? 'lb-friends-denied' : 'lb-friends-ask'),
      children: <Widget>[
        Text(
          denied ? loc.lbFriendsDenied : loc.lbFriendsAskText,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkC, fontSize: 16),
        ),
        const SizedBox(height: 14),
        AppButton(
          denied ? loc.lbRetry : loc.lbFriendsAskBtn,
          key: ValueKey<String>(denied ? 'lb-friends-retry' : 'lb-friends-ask-btn'),
          kind: BtnKind.primary,
          leading: lb.friendsBusy ? busySpinner(pal.accentInkC) : null,
          onTap: lb.friendsBusy ? null : () => unawaited(_askFriends()),
        ),
      ],
    );
  }

  Widget _friendsEmptyCard(BuildContext context, AppLocalizations loc) {
    final Palette pal = Palette.of(context);
    return _card(
      context,
      key: const ValueKey<String>('lb-friends-empty'),
      children: <Widget>[
        Text(
          loc.lbFriendsEmpty,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkC, fontSize: 16),
        ),
        const SizedBox(height: 14),
        AppButton(
          loc.invBtn,
          key: const ValueKey<String>('lb-friends-invite'),
          icon: Icons.person_add_alt,
          onTap: () => unawaited(openInvite(context)),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, {required Key key, required List<Widget> children}) {
    final Palette pal = Palette.of(context);
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: pal.boardC,
        border: pal.hcBorder,
        borderRadius: BorderRadius.circular(18),
        boxShadow: <BoxShadow>[BoxShadow(color: pal.edgeC, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _joinCard(BuildContext context, LeaderboardController lb, AppLocalizations loc) {
    final Palette pal = Palette.of(context);
    final bool ready = lb.ready;
    return _card(
      context,
      key: const ValueKey<String>('lb-join-card'),
      children: <Widget>[
        Text(
          loc.lbJoinTitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkC, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          ready ? loc.lbJoinTextReady : loc.lbJoinText,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkSoftC, fontSize: 16),
        ),
        const SizedBox(height: 14),
        AppButton(
          ready ? loc.lbJoinBtnReady : loc.lbJoinBtn,
          key: const ValueKey<String>('lb-join'),
          kind: BtnKind.primary,
          leading: lb.busy ? busySpinner(pal.accentInkC) : null,
          onTap: lb.busy ? null : () => unawaited(_join()),
        ),
        const SizedBox(height: 10),
        AppButton(loc.lbJoinLater, key: const ValueKey<String>('lb-later'), onTap: () => Navigator.of(context).maybePop()),
        const SizedBox(height: 10),
        Text(
          loc.lbJoinNote,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkSoftC, fontSize: 13),
        ),
      ],
    );
  }

  Widget _offlineCard(BuildContext context, LeaderboardController lb, AppLocalizations loc) {
    final Palette pal = Palette.of(context);
    final TextStyle lab = TextStyle(color: pal.inkSoftC, fontSize: 15);
    final TextStyle val = TextStyle(color: pal.inkC, fontSize: 16, fontWeight: FontWeight.w700);
    return _card(
      context,
      key: const ValueKey<String>('lb-offline-card'),
      children: <Widget>[
        Text(
          loc.lbOfflineTitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkC, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          loc.lbOfflineText,
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkSoftC, fontSize: 16),
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(child: Text(loc.lbWeek, style: lab)),
            Text(loc.lbPts(lbFmt(lb.weekPts, loc.localeName)), style: val),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: <Widget>[
            Expanded(child: Text(loc.lbAll, style: lab)),
            Text(loc.lbPts(lbFmt(lb.total, loc.localeName)), style: val),
          ],
        ),
        const SizedBox(height: 14),
        AppButton(loc.lbRetry, key: const ValueKey<String>('lb-retry'), onTap: () => unawaited(_retry())),
      ],
    );
  }

  Widget _seg(Palette pal, List<(String, String, Key)> items, String current, void Function(String) onPick) => Container(
    padding: const EdgeInsets.all(4),
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: pal.cellC, border: pal.hcBorder, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: <Widget>[
        for (int i = 0; i < items.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _segBtn(pal, items[i].$2, items[i].$1 == current, () => onPick(items[i].$1), items[i].$3)),
        ],
      ],
    ),
  );

  List<Widget> _tabs(BuildContext context, AppLocalizations loc) {
    final Palette pal = Palette.of(context);
    Widget seg(List<(String, String, Key)> items, String current, void Function(String) onPick) => _seg(pal, items, current, onPick);
    return <Widget>[
      seg(
        <(String, String, Key)>[
          ('points', loc.lbTabPoints, const ValueKey<String>('lbt-points')),
          ('level', loc.lbTabLevel, const ValueKey<String>('lbt-level')),
        ],
        _tab,
        (String t) => _select(tab: t),
      ),
      if (_tab == 'points')
        seg(
          <(String, String, Key)>[('week', loc.lbWeek, const ValueKey<String>('lbs-week')), ('all', loc.lbAll, const ValueKey<String>('lbs-all'))],
          _span,
          (String s) => _select(span: s),
        ),
    ];
  }

  Widget _segBtn(Palette pal, String label, bool on, VoidCallback onTap, Key key) {
    return Semantics(
      button: true,
      selected: on,
      label: label,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? pal.boardC : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: on ? <BoxShadow>[BoxShadow(color: pal.edgeC, offset: const Offset(0, 2))] : null,
          ),
          child: withSelectedMark(
            pal,
            FitText(
              label,
              style: TextStyle(color: pal.inkC, fontSize: 16, fontWeight: FontWeight.w700),
              minFont: 12,
              maxLines: 3,
            ),
            on,
          ),
        ),
      ),
    );
  }

  List<Widget> _board(
    BuildContext context,
    AppController app,
    LeaderboardController lb,
    AppLocalizations loc,
    LbBoard? b, {
    bool friends = false,
  }) {
    final Palette pal = Palette.of(context);
    final LbKind k = _kind;
    final String lang = loc.localeName;
    String label(int v) => k == LbKind.level ? loc.lbLvl(lbFmt(v, lang)) : loc.lbPts(lbFmt(v, lang));
    final String note = switch (k) {
      LbKind.week => weekResetText(loc, lb.now()),
      LbKind.all => loc.lbAllNote,
      LbKind.level => loc.lbLevelNote,
    };
    final LbMine? mine = b?.mine;
    final int local = lb.localValue(k);
    // 1.4.5: sırayı Play verdiyse Play'in puanı; vermediyse telefondaki puan "Bu telefonda" diye ayrı yazılır (sıralama puanı sanılmasın)
    final bool ranked = mine?.ranked ?? false;
    final int myVal = ranked ? mine!.value : local;
    final LbMissing why = friends ? LbMissing.none : lb.missingReason(k); // açıklama Herkes tablosunun yanıtına dayanır
    final TextStyle sub = TextStyle(color: pal.inkC, fontSize: 14);
    final String you = lb.playerName == null ? loc.lbYou : '${loc.lbYou} (${lb.playerName})';
    final List<Widget> out = <Widget>[
      // bağlantı yokken önbellekteki tablo gösteriliyorsa bunu açıkça söyle
      if (!friends && lb.offline && b != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            key: const ValueKey<String>('lb-offline-note'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ExcludeSemantics(child: Icon(Icons.cloud_off_outlined, size: 18, color: pal.inkC)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  loc.lbOfflineCached,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: pal.inkC, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          note,
          key: const ValueKey<String>('lb-note'),
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkSoftC, fontSize: 14),
        ),
      ),
      Container(
        key: const ValueKey<String>('lb-me'),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Color.alphaBlend(rgba(pal.accent, 0.14), pal.boardC), border: pal.hcBorder, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    loc.lbYourRank,
                    style: TextStyle(color: pal.inkC, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                // dar ekranda / büyük yazıda sıra ve değer taşmasın: gerekirse birlikte küçülür
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          ranked ? '#${lbFmt(mine!.rank, lang)}' : '–',
                          style: TextStyle(color: pal.inkC, fontSize: 20, fontWeight: FontWeight.w700),
                        ),
                        if (ranked || myVal <= 0) ...<Widget>[
                          const SizedBox(width: 12),
                          Text(
                            ranked ? label(myVal) : loc.lbUnranked,
                            // vurgulu zeminde soluk mürekkep 4.5:1'in altına düşüyor (açık tema 4.46) → koyu mürekkep
                            style: TextStyle(color: pal.inkC, fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (local > 0 && (!ranked || why == LbMissing.notSent))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(loc.lbOnPhone(label(local)), key: const ValueKey<String>('lb-on-phone'), style: sub.copyWith(fontWeight: FontWeight.w700)),
              ),
            if (mine != null && !ranked)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(loc.lbOnPlay(label(mine.value)), key: const ValueKey<String>('lb-on-play'), style: sub),
              ),
            if (lb.playerName != null || lb.verifying)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  lb.playerName != null ? loc.lbAccount(lb.playerName!) : loc.commonLoading,
                  key: const ValueKey<String>('lb-account'),
                  style: sub,
                ),
              ),
          ],
        ),
      ),
      ..._missing(context, lb, loc, why),
      if (myVal <= 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            loc.lbFirstHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: pal.inkC, fontSize: 15),
          ),
        ),
    ];
    if (b == null) {
      out.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Text(
            loc.commonLoading,
            textAlign: TextAlign.center,
            style: TextStyle(color: pal.inkSoftC, fontSize: 15),
          ),
        ),
      );
      return out;
    }
    // 1.4.3: kendi satırın denetleyicide bir kez belirlenir (ad + sıra); değer farkı yüzünden iki kez görünmez
    for (int i = 0; i < b.rows.length; i++) {
      final LbRow r = b.rows[i];
      final bool me = i == b.meIndex;
      out.add(_row(pal, loc, r.rank, me ? you : r.name, label(me && ranked ? mine!.value : r.value), me, lang));
    }
    if (mine != null && ranked && b.meIndex == null) {
      out.add(
        Padding(
          key: const ValueKey<String>('lb-gap'),
          padding: const EdgeInsets.symmetric(vertical: 2),
          // yalnız görsel ayraç: ekran okuyucu "üç nokta" diye okumasın
          child: ExcludeSemantics(
            child: Text(
              '⋯',
              textAlign: TextAlign.center,
              style: TextStyle(color: pal.inkSoftC, fontSize: 18),
            ),
          ),
        ),
      );
      out.add(_row(pal, loc, mine.rank, you, label(mine.value), true, lang));
    }
    return out;
  }

  /// 1.4.3: Play kendi puanını vermediğinde kartın altındaki açıklama: henüz gönderilmedi (Yeniden dene) ya da profil gizli (Nasıl açılır?).
  List<Widget> _missing(BuildContext context, LeaderboardController lb, AppLocalizations loc, LbMissing why) {
    if (why == LbMissing.none) return const <Widget>[];
    final Palette pal = Palette.of(context);
    final bool hidden = why == LbMissing.hidden;
    final (String text, String id) = switch (why) {
      LbMissing.hidden => (loc.lbHiddenText, 'lb-why-hidden'),
      LbMissing.unverified => (loc.lbUnverified, 'lb-why-unverified'),
      LbMissing.changed => (loc.lbAccountChangedTitle, 'lb-why-changed'),
      _ => (loc.lbNotSentText, 'lb-why-notsent'),
    };
    return <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          text,
          key: ValueKey<String>(id),
          textAlign: TextAlign.center,
          style: TextStyle(color: pal.inkC, fontSize: 15),
        ),
      ),
      Center(
        child: TextButton(
          key: ValueKey<String>(hidden ? 'lb-why-how' : 'lb-why-retry'),
          onPressed: hidden ? () => unawaited(openHowVisible(context)) : () => unawaited(_retry()),
          // bağlantı: koyu mürekkep + alt çizgi (Puan nasıl hesaplanır? ile aynı)
          child: Text(
            hidden ? loc.lbVisibleHow : loc.lbRetry,
            style: TextStyle(color: pal.inkC, fontSize: 15, fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: pal.inkC),
          ),
        ),
      ),
      const SizedBox(height: 6),
    ];
  }

  Widget _row(Palette pal, AppLocalizations loc, int rank, String name, String value, bool me, String lang) {
    final bool medal = rank >= 1 && rank <= 3;
    final String rankTxt = lbFmt(rank, lang);
    // TalkBack satırı tek parça okur: "1. sıra, Ahmet, 9.000 puan"
    return Semantics(
      container: true,
      label: loc.lbRowA11y(rankTxt, name, value),
      child: ExcludeSemantics(
        child: Container(
          key: me ? const ValueKey<String>('lb-row-me') : null,
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: me ? Color.alphaBlend(rgba(pal.accent, 0.14), pal.boardC) : pal.boardC,
            border: me ? Border.all(color: pal.accentC, width: 2) : pal.hcBorder,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              // sıra rozeti: kısa sayıda daire, uzun sayıda sayıyla birlikte genişleyen hap (yazı küçülmez)
              Container(
                key: const ValueKey<String>('lb-rank'),
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: medal ? pal.accentC : pal.cellC, borderRadius: BorderRadius.circular(17)),
                child: Text(
                  rankTxt,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(color: medal ? pal.accentInkC : pal.inkC, fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: pal.inkC, fontSize: 16, fontWeight: me ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              // uzun değer taşmasın: ada en az yarı yer kalır, değer gerekirse küçülür
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    value,
                    maxLines: 1,
                    // kendi satırın vurgulu zeminde: koyu mürekkep (açık temada soluk mürekkep 4.46:1 kalıyordu)
                    style: TextStyle(color: me ? pal.inkC : pal.inkSoftC, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _footer(BuildContext context, AppLocalizations loc, {bool invite = true}) {
    final Palette pal = Palette.of(context);
    return <Widget>[
      const SizedBox(height: 8),
      if (invite)
        AppButton(loc.invBtn, key: const ValueKey<String>('lb-invite'), icon: Icons.person_add_alt, onTap: () => unawaited(openInvite(context))),
      Center(
        child: TextButton(
          key: const ValueKey<String>('lb-how'),
          onPressed: () => unawaited(openHowPoints(context)),
          // bağlantı: koyu mürekkep + alt çizgi (vurgu rengi açık temada 4.27:1 kalıyordu)
          child: Text(
            loc.lbHow,
            style: TextStyle(color: pal.inkC, fontSize: 15, fontWeight: FontWeight.w700, decoration: TextDecoration.underline, decorationColor: pal.inkC),
          ),
        ),
      ),
    ];
  }
}
