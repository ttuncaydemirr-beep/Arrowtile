// Arrowtile — invite.dart: Faz B (1.4.0) arkadaş daveti (docs/31 kararlar 4, 5, 9).
// Yalnızca WhatsApp (yoksa genel paylaşım penceresi), ödülsüz, mağaza bağlantılı. Mesajda oyuncunun seviyesi yazar; hiç seviye
// bitirmemişse genel mesaj. Kişi listesine erişilmez; gönderimi oyuncu kendisi yapar. Yeni paket/izin yok (MainActivity "share").
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/leaderboard.dart';
import '../l10n/app_localizations.dart';
import '../services/play_games_service.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import 'tokens.dart';
import 'widgets.dart';

/// Davet mesajı (mesaj + yeni satır + mağaza bağlantısı).
String inviteMessage(AppLocalizations loc, AppController app) {
  final bool any = app.save.stars.isNotEmpty;
  final String msg = any ? loc.invMessage(lbFmt(app.save.unlocked, loc.localeName)) : loc.invMessageNew;
  return '$msg\n$kStoreUrl';
}

Future<void> openInvite(BuildContext context) {
  final AppController app = AppScope.read(context);
  final AppLocalizations loc = locOf(context);
  final String text = inviteMessage(loc, app);
  return showSheet<void>(context, builder: (BuildContext ctx) {
    final Palette pal = Palette.of(ctx);
    return Column(key: const ValueKey<String>('invite-sheet'), mainAxisSize: MainAxisSize.min, children: <Widget>[
      sheetTitle(ctx, loc.invTitle),
      sheetText(ctx, loc.invText),
      Container(
        key: const ValueKey<String>('invite-preview'),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: pal.cellC, border: pal.hcBorder, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: TextStyle(color: pal.inkC, fontSize: 15)),
      ),
      actionsColumn(<Widget>[
        AppButton(loc.invWhatsapp,
            key: const ValueKey<String>('inv-wa'),
            kind: BtnKind.primary,
            icon: Icons.chat_outlined,
            onTap: () {
              Navigator.of(ctx).pop();
              unawaited(InviteShare.whatsapp(text));
            }),
        AppButton(loc.invOther,
            key: const ValueKey<String>('inv-other'),
            icon: Icons.share_outlined,
            onTap: () {
              Navigator.of(ctx).pop();
              unawaited(InviteShare.other(text));
            }),
        AppButton(loc.commonClose, kind: BtnKind.ghost, onTap: () => Navigator.of(ctx).pop()),
      ]),
    ]);
  });
}
