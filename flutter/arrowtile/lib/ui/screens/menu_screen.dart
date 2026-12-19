// Arrowtile — menu_screen.dart: ana menü (index.html #scr-menu).
import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/ads_rules.dart' show AdScreen;
import '../../core/daily.dart' as daily;
import '../../core/economy.dart' as eco;
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../state/app_scope.dart';
import '../ad_banner.dart';
import '../flow.dart';
import '../invite.dart';
import '../tokens.dart';
import '../widgets.dart';
import 'daily_dialogs.dart';
import 'leaderboard_screen.dart';
import 'map_screen.dart';
import 'privacy_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppController app = AppScope.of(context);
    final AppLocalizations loc = locOf(context);
    final Palette pal = Palette.of(context);
    final bool anyProgress = app.save.stars.isNotEmpty;
    final eco.DailyStatus st = eco.dailyStatus(app.save, app.today());
    final daily.StreakInfo info = daily.streakInfo(app.save.dp, app.today());
    // "Devam" anında açılsın: sonsuz seviyeyi önceden üret
    if (app.save.unlocked > app.prebuilt.length) app.prefetchNext(app.save.unlocked - 1);

    return PopScope(
      // 1.3.0 (çıkış düzenlemesi): ana menüde geri hareketi uygulamayı hemen kapatmaz, önce onay penceresi açar
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop) unawaited(confirmExit(context));
      },
      child: ScreenScaffold(
        child: Column(children: <Widget>[
          // 1.2.1 (docs/27 §A2): Ayarlar üst çubukta (dişli simgesi, erişilebilir etiket "Ayarlar" 4 dilde); alttaki düğme kalktı →
          // menünün en alt düğmesi banner'dan uzaklaştı. RTL'de Row kendiliğinden aynalanır (dişli sağda, jeton solda).
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: <Widget>[
              IconSquareButton(
                key: const ValueKey<String>('menu-settings'),
                icon: Icons.settings_outlined,
                semanticLabel: loc.menuSettings,
                onTap: () => Navigator.of(context).push(fadeRoute<void>(const SettingsScreen())),
              ),
              const Spacer(),
              const LbAskPrompt(),
              const CoinPill(),
            ]),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: <Widget>[
                  Center(
                    child: Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: <BoxShadow>[BoxShadow(color: pal.edgeC, offset: const Offset(0, 6))],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset('assets/images/icon.png', width: 132, height: 132, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 4 + 10, 0, 10),
                    child: Text(loc.appName,
                        textAlign: TextAlign.center, style: TextStyle(color: pal.inkC, fontSize: 30, fontWeight: FontWeight.w700)),
                  ),
                  AppButton(anyProgress ? loc.menuContinue(app.save.unlocked) : loc.menuPlay,
                      kind: BtnKind.primary, big: true, onTap: () => unawaited(startLevel(context, app.save.unlocked))),
                  const SizedBox(height: 14),
                  Row(children: <Widget>[
                    Expanded(
                      child: AppButton(loc.menuMap,
                          icon: Icons.map_outlined,
                          onTap: () => Navigator.of(context).push(fadeRoute<void>(const MapScreen()))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(loc.menuShop,
                          icon: Icons.shopping_bag_outlined,
                          onTap: () => Navigator.of(context).push(fadeRoute<void>(const ShopScreen()))),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  // 1.4.0 Faz B (docs/31 karar 5): Sıralama | Davet et
                  Row(children: <Widget>[
                    Expanded(
                      child: AppButton(loc.lbMenu,
                          key: const ValueKey<String>('menu-lb'),
                          icon: Icons.leaderboard_outlined,
                          onTap: () => Navigator.of(context).push(fadeRoute<void>(const LeaderboardScreen()))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(loc.invMenu,
                          key: const ValueKey<String>('menu-invite'),
                          icon: Icons.person_add_alt_outlined,
                          onTap: () => unawaited(openInvite(context))),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  AppButton(loc.dpMenu,
                      icon: Icons.calendar_month_outlined,
                      alignStart: true,
                      sub: info.doneToday ? loc.dpDone : loc.dpStreak(info.current),
                      subColor: info.doneToday ? pal.successC : pal.inkSoftC,
                      onTap: () => unawaited(openCalendar(context))),
                  const SizedBox(height: 14),
                  Stack(alignment: AlignmentDirectional.centerEnd, children: <Widget>[
                    AppButton(loc.menuDaily,
                        icon: Icons.card_giftcard,
                        iconColor: pal.dangerC,
                        alignStart: true,
                        sub: st.canClaim ? loc.menuDailyReady : null,
                        onTap: () => unawaited(openDailyReward(context))),
                    if (st.canClaim)
                      PositionedDirectional(
                        end: 14,
                        child: IgnorePointer(
                          child: Container(width: 14, height: 14, decoration: BoxDecoration(color: pal.dangerC, shape: BoxShape.circle)),
                        ),
                      ),
                  ]),
                ]),
              ),
            ),
          ),
          // banner (docs/15 §3): yalnızca ana menü ve harita; 1.2.1: hak varsa yer önceden ayrılır (kayma yok), üstünde 16 dp boşluk;
          // reklamsızda / kontrol grubunda yer kaplamaz; içerik üstte kalır
          const AdBannerSlot(screen: AdScreen.menu),
        ]),
      ),
    );
  }
}

/// 1.4.1 (docs/43 karar 17b): sıralamaya katılım sorusu. Oyuncu en az bir seviye bitirdikten sonra YALNIZ ana menüde, menü en
/// üstteyken (seviye içinde, başka pencere ya da reklam açıkken değil) bir kez. Göründüğü anda "soruldu" kaydedilir; geri tuşu /
/// dışarı dokunma / uygulamanın kapanması onay sayılmaz. İki düğme eşit (aynı tür, aynı genişlik). Ayarlar'dan ve Sıralama
/// kartından katılım her zaman açık kalır.
class LbAskPrompt extends StatefulWidget {
  const LbAskPrompt({super.key});

  @override
  State<LbAskPrompt> createState() => _LbAskPromptState();
}

class _LbAskPromptState extends State<LbAskPrompt> {
  bool _scheduled = false;

  @override
  Widget build(BuildContext context) {
    final AppController app = AppScope.of(context);
    final bool current = ModalRoute.of(context)?.isCurrent ?? true; // rota değişince yeniden kurulur
    return ListenableBuilder(
      listenable: app.lb,
      builder: (BuildContext context, _) {
        if (current && !_scheduled && app.lb.shouldAsk) {
          _scheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scheduled = false;
            if (mounted) unawaited(_show());
          });
        }
        return const SizedBox.shrink();
      },
    );
  }

  Future<void> _show() async {
    final AppController app = AppScope.read(context);
    // reklam veya onay formu (UMP) sürerken soru açılmaz (karar 17b): bitmesi beklenir, sonra koşullar yeniden denetlenir
    while (true) {
      while (mounted && _adBusy(app)) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (!mounted) return;
      await app.waitConsentIdle();
      if (!mounted) return;
      if (!_adBusy(app)) break;
    }
    if (!app.lb.shouldAsk || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final AppLocalizations loc = locOf(context);
    final NavigatorState nav = Navigator.of(context);
    app.lb.markAsked(); // bir kez: pencere göründüğü anda kayda yazılır
    final bool? join = await showSheet<bool>(context, builder: (BuildContext ctx) {
      return Column(
        key: const ValueKey<String>('lb-ask'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          sheetTitle(ctx, loc.lbAskTitle),
          sheetText(ctx, loc.lbAskText),
          actionsColumn(<Widget>[
            _equal(AppButton(loc.lbAskYes, key: const ValueKey<String>('lb-ask-yes'), onTap: () => Navigator.of(ctx).pop(true)),
                <String>[loc.lbAskYes, loc.lbAskNo]),
            _equal(AppButton(loc.lbAskNo, key: const ValueKey<String>('lb-ask-no'), onTap: () => Navigator.of(ctx).pop(false)),
                <String>[loc.lbAskYes, loc.lbAskNo]),
          ]),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: AppButton(loc.privacyTitle,
                key: const ValueKey<String>('lb-ask-privacy'),
                kind: BtnKind.ghost,
                onTap: () => nav.push(fadeRoute<void>(const PrivacyScreen()))),
          ),
        ],
      );
    });
    if (!mounted) return;
    if (join == true) {
      await joinLeaderboard(context); // hesap hazırsa doğrudan, değilse Play Games girişi; başarısızlıkta lbJoinFailed
    } else if (join == false) {
      app.lb.declineAsk();
    }
    // null (geri tuşu / dışarı dokunma): onay da ret de sayılmaz; soru bir daha sorulmaz
  }

  /// Tam ekran reklam gösterimi bekleniyor / ekranda / geç belirme penceresi açık ya da onay formu (UMP) açık.
  static bool _adBusy(AppController app) =>
      app.mon.adHoldActive || app.mon.adOnScreen || app.mon.lateWindowOpen || app.consentBusy;

  /// İki düğme her dilde ve yazı boyutunda AYNI boyutta (karar 17b): görünmez kopyalar en uzun etiketin yüksekliğini verir.
  static Widget _equal(Widget button, List<String> labels) => Stack(children: <Widget>[
        for (final String l in labels)
          ExcludeSemantics(child: IgnorePointer(child: Opacity(opacity: 0, child: AppButton(l, onTap: () {})))),
        Positioned.fill(child: button),
      ]);
}
