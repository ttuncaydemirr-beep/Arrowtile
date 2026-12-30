// Arrowtile — path_guide.dart: Yol Göstergesi satın alma akışı ve durum satırı (Mağaza, Ayarlar, oyun ekranı ortak). 1.5.0.
import 'package:flutter/material.dart';

import '../core/economy.dart' as eco;
import '../l10n/app_localizations.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Onaysız ödeme (onay penceresinden sonra ya da deneme sonu penceresinden çağrılır). Jeton yetmezse eksik miktarı söyler.
void payPathGuide(AppController app, AppLocalizations loc) {
  if (app.save.aimPath) return;
  if (!eco.buyPathGuide(app.save)) {
    app.sfx.error();
    app.buzz('error');
    app.toast(loc.pathNeed(eco.kPathGuidePrice - app.save.coins));
    return;
  }
  app.commit();
  app.telemetry.settingChanged(name: 'path_guide', value: 'bought');
  app.sfx.coin();
  app.toast(loc.shopBought);
}

/// "Satın al": jeton yetiyorsa önce onay sorar.
void buyPathGuide(BuildContext context) {
  final AppController app = AppScope.read(context);
  final AppLocalizations loc = AppLocalizations.of(context);
  if (app.save.aimPath || app.save.coins < eco.kPathGuidePrice) {
    payPathGuide(app, loc);
    return;
  }
  confirmBox(context, loc.pathConfirm(eco.kPathGuidePrice), () => payPathGuide(app, loc), yesLabel: loc.shopBuy);
}

/// Fiyat + kalan deneme ya da "Senin".
class PathGuideStatus extends StatelessWidget {
  const PathGuideStatus({super.key});
  @override
  Widget build(BuildContext context) {
    final AppController app = AppScope.of(context);
    final AppLocalizations loc = locOf(context);
    final Palette pal = Palette.of(context);
    final TextStyle st = TextStyle(color: pal.inkSoftC, fontSize: 14, fontWeight: FontWeight.w700);
    if (app.save.aimPath) return Text(loc.shopOwned, style: st);
    final int left = eco.aimTrialLeft(app.save);
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      Icon(Icons.monetization_on, size: 20, color: pal.coinInkC),
      const SizedBox(width: 4),
      Flexible(child: Text('${loc.shopPrice(eco.kPathGuidePrice)}${left > 0 ? ' · ${loc.pathTrialLeft(left)}' : ''}', style: st)),
    ]);
  }
}
