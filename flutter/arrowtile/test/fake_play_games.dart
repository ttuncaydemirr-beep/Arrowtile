// Sahte Play Games (Faz B testleri): ağ/eklenti yok; çağrılar kaydedilir.
import 'dart:async';

import 'package:arrowtile/services/play_games_service.dart';

class FakePlayGames implements PlayGamesApi {
  bool authenticated = false;
  bool signInOk = true;
  bool online = true;
  PgPlayer? me = const PgPlayer('player-A', 'Oyuncu A');
  List<LbRow> rows = const <LbRow>[LbRow(1, 'Birinci', 9000), LbRow(2, 'İkinci', 8000)];
  LbMine? myRank;
  /// doluysa signIn() bu tamamlanana kadar bekler ("işlem sürüyor" göstergesi testi)
  Completer<void>? signInGate;
  /// doluysa submit() bu tamamlanana kadar bekler (gönderim sırasında yeni puan testi)
  Completer<void>? submitGate;

  int authCalls = 0;
  int signInCalls = 0;
  int playerCalls = 0;
  final List<(String, int)> submitted = <(String, int)>[];
  final List<String> topCalls = <String>[];

  @override
  Future<bool> isAuthenticated() async {
    authCalls++;
    return authenticated;
  }

  @override
  Future<bool> signIn() async {
    signInCalls++;
    if (signInGate != null) await signInGate!.future;
    if (signInOk) authenticated = true;
    return signInOk;
  }

  @override
  Future<PgPlayer?> player() async {
    playerCalls++;
    return authenticated ? me : null;
  }

  @override
  Future<bool> submit(String board, int value) async {
    if (submitGate != null) await submitGate!.future;
    if (!online) return false;
    submitted.add((board, value));
    return true;
  }

  @override
  Future<List<LbRow>?> top(String board, LbSpan span, int max) async {
    topCalls.add(board);
    return online ? rows : null;
  }

  @override
  Future<LbMine?> mine(String board, LbSpan span) async {
    mineCalls++;
    return online ? myRank : null;
  }

  int mineCalls = 0;

  // 1.4.1 karar 16: arkadaş tablosu. Gerçek paket gibi: izin yoksa çağrı Google onay penceresini AÇAR ([consentDialogs]),
  // oyuncunun yanıtı [acceptConsent]; ret → denied.
  bool friendsGranted = false;
  bool acceptConsent = true;
  List<LbRow> friendRows = const <LbRow>[LbRow(1, 'Arkadaş Bir', 7000), LbRow(2, 'Oyuncu A', 5000)];
  LbMine? friendsMyRank = const LbMine(2, 5000);
  /// doluysa friendsTop() bu tamamlanana kadar bekler (onay penceresi açıkken / yükleme sürerken)
  Completer<void>? friendsGate;
  int consentDialogs = 0;
  final List<String> friendsTopCalls = <String>[];
  int friendsMineCalls = 0;

  @override
  Future<LbFriendsResult> friendsTop(String board, LbSpan span, int max) async {
    friendsTopCalls.add(board);
    if (!online) return const LbFriendsResult(LbFriendsStatus.failed);
    if (!friendsGranted) {
      consentDialogs++;
      if (friendsGate != null) await friendsGate!.future;
      if (!acceptConsent) return const LbFriendsResult(LbFriendsStatus.denied);
      friendsGranted = true;
    } else if (friendsGate != null) {
      await friendsGate!.future;
    }
    return LbFriendsResult(LbFriendsStatus.ok, friendRows);
  }

  @override
  Future<LbMine?> friendsMine(String board, LbSpan span) async {
    friendsMineCalls++;
    return online && friendsGranted ? friendsMyRank : null;
  }
}
