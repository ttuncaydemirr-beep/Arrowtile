// YALNIZCA inceleme laboratuvarı (sohbet/test-laboratuvari). Mağazaya gitmez, ana dala alınmaz.
// Gerçek 1.4.5 arayüzü ve kuralları; reklam ve Play Games sahte. Ortam: LAB_OFFLINE=1, LAB_NOAD=1, LAB_PG=0
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../app.dart';
import '../main.dart' show registerFontLicense;
import '../services/play_games_service.dart';
import '../state/app_controller.dart';
import 'fake_ads_platform.dart';
import 'fake_play_games.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicense();
  final Map<String, String> env = Platform.environment;
  final FakePlatform ads = FakePlatform()
    ..isOnline = env['LAB_OFFLINE'] != '1'
    ..interstitialOk = env['LAB_NOAD'] != '1'
    ..rewardedOk = env['LAB_NOAD'] != '1'
    ..loadOk = env['LAB_NOAD'] != '1';
  final FakePlayGames pg = FakePlayGames()
    ..authenticated = env['LAB_PG'] != '0'
    ..online = env['LAB_OFFLINE'] != '1'
    ..myRank = const LbMine(7, 5400)
    ..rows = <LbRow>[for (int i = 1; i <= 20; i++) LbRow(i, i == 7 ? 'Oyuncu A' : 'Oyuncu $i', 15000 - i * 700, i == 7 ? 'player-A' : 'p$i')];
  final AppController app = await AppController.create(adsPlatform: ads, playGames: pg);
  int seen = 0;
  Timer.periodic(const Duration(seconds: 1), (_) {
    for (; seen < ads.calls.length; seen++) {
      stdout.writeln('[REKLAM] ${DateTime.now().toIso8601String()} ${ads.calls[seen]}');
    }
  });
  runApp(ArrowtileApp(controller: app));
}
