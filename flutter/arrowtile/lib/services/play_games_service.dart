// Arrowtile — play_games_service.dart: Google Play Games Services erişimi (1.4.0 Faz B, docs/31).
// Uygulamanın geri kalanı games_services eklentisine DOĞRUDAN dokunmaz; yalnızca bu arayüzü kullanır (testlerde sahte uygulama).
//
// Gizlilik (karar 10, 13): [isAuthenticated] oyuncu adı/kimliği OKUMAZ (MainActivity "pg" kanalı, yalnızca evet/hayır). Oyuncu
// bilgisi ([player]) yalnızca oyuncu "Sıralamaya katıl"a bastıktan sonra ya da daha önce katılmış oyuncuda hesap karşılaştırması
// için okunur. Kimlik ve ad bellekte kalır; kayda, loglara ve Crashlytics'e yazılmaz.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:games_services/games_services.dart' as gs;

/// Tablo görünüm aralığı.
enum LbSpan { week, allTime }

/// Lider tablosu satırı.
class LbRow {
  final int rank;
  final String name;
  final int value;

  /// Play Games oyuncu kimliği (1.4.3: kendi satırını bulmak için; yalnızca bellekte, kaydedilmez). Gizlilik ayarı yüzünden boş olabilir.
  final String? id;
  const LbRow(this.rank, this.name, this.value, [this.id]);
}

/// Oyuncunun kendi sırası (null: tabloda yok).
/// 1.4.5: [rank] 0 = Play puanı tutuyor ama herkese açık sıra vermiyor (gizli profil, gizlenen puan …).
class LbMine {
  final int rank;
  final int value;
  const LbMine(this.rank, this.value);
  bool get ranked => rank > 0;
}

/// 1.4.3: games_services 5.3.0, Play oyuncunun puanını vermediğinde (puan yok / gizli profil) null yerine bu hatayı döndürür
/// (Leaderboards.kt getPlayerScoreObject: data == null → "failed_to_get_score" / "Failed to get the score"). Bu "puan yok" sayılır;
/// zaman aşımı ve diğer hatalar gerçek hatadır.
bool pgIsNoScore(Object e) => e is PlatformException && e.code == 'failed_to_get_score' && e.message == 'Failed to get the score';

/// Oturum açmış oyuncu (yalnızca bellekte).
class PgPlayer {
  final String id;
  final String name;
  const PgPlayer(this.id, this.name);
}

abstract class PlayGamesApi {
  /// Açılıştaki sessiz giriş başarılı mı? Hata / Google Play hizmetleri yok → false. Oyuncu bilgisi okunmaz.
  Future<bool> isAuthenticated();

  /// Play Games giriş penceresi (gerekirse). Başarılıysa true.
  Future<bool> signIn();

  /// Oturum açmış oyuncu; yoksa null. YALNIZCA katılmış oyuncu için çağrılır.
  Future<PgPlayer?> player();

  /// Puan gönder. Başarılıysa true (ağ yok / hata → false).
  Future<bool> submit(String board, int value);

  /// İlk [max] satır (herkese açık görünüm). Hata → null.
  Future<List<LbRow>?> top(String board, LbSpan span, int max);

  /// Oyuncunun kendi sırası. Play'de puan/sıra yoksa null; 1.4.3: hata / zaman aşımında istisna fırlatır ("yok" ile karışmasın).
  Future<LbMine?> mine(String board, LbSpan span);
}

/// Gerçek uygulama: games_services 5.3.0 + MainActivity "com.arrowtile.puzzle/pg" kanalı.
class GamesServicesApi implements PlayGamesApi {
  static const MethodChannel _pg = MethodChannel('com.arrowtile.puzzle/pg');
  static const Duration _timeout = Duration(seconds: 20);

  gs.TimeScope _scope(LbSpan s) => s == LbSpan.week ? gs.TimeScope.week : gs.TimeScope.allTime;

  @override
  Future<bool> isAuthenticated() async {
    try {
      return (await _pg.invokeMethod<bool>('isAuthenticated')) ?? false; // yerel görev her zaman sonuçlanır (zaman aşımı yok)
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> signIn() async {
    try {
      await gs.GameAuth.signIn().timeout(const Duration(seconds: 90)); // pencere açık kalabilir
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<PgPlayer?> player() async {
    try {
      final gs.PlayerData? p = await gs.GameAuth.player.first.timeout(_timeout);
      final String? id = p?.playerID;
      if (p == null || id == null || id.isEmpty) return null;
      return PgPlayer(id, p.displayName);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> submit(String board, int value) async {
    try {
      await gs.Leaderboards.submitScore(score: gs.Score(androidLeaderboardID: board, value: value)).timeout(_timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<LbRow>?> top(String board, LbSpan span, int max) async {
    try {
      final List<gs.LeaderboardScoreData>? r = await gs.Leaderboards.loadLeaderboardScores(
              androidLeaderboardID: board, scope: gs.PlayerScope.global, timeScope: _scope(span), maxResults: max, forceRefresh: true)
          .timeout(_timeout);
      if (r == null) return null;
      return <LbRow>[for (final gs.LeaderboardScoreData d in r) LbRow(d.rank, d.scoreHolder.displayName, d.rawScore, d.scoreHolder.playerID)];
    } catch (_) {
      return null;
    }
  }

  @override
  Future<LbMine?> mine(String board, LbSpan span) async {
    final gs.LeaderboardScoreData? d;
    try {
      d = await gs.Leaderboards.getPlayerScoreObject(androidLeaderboardID: board, scope: gs.PlayerScope.global, timeScope: _scope(span))
          .timeout(_timeout);
    } catch (e) {
      if (pgIsNoScore(e)) return null; // Play'de puan/sıra yok
      rethrow;
    }
    if (d == null || d.rawScore <= 0) return null;
    return LbMine(d.rank > 0 ? d.rank : 0, d.rawScore); // 1.4.5: sıra yoksa da Play'in tuttuğu puan atılmaz
  }
}

/// Davet: WhatsApp'a gönder (yoksa genel paylaşım) ya da doğrudan genel paylaşım. MainActivity "share" kanalı (yeni paket yok).
class InviteShare {
  static const MethodChannel _share = MethodChannel('com.arrowtile.puzzle/share');

  /// "whatsapp" | "chooser" | "fail"
  static Future<String> whatsapp(String text) async {
    try {
      return (await _share.invokeMethod<String>('whatsapp', <String, String>{'text': text})) ?? 'fail';
    } catch (_) {
      return 'fail';
    }
  }

  static Future<bool> other(String text) async {
    try {
      return (await _share.invokeMethod<bool>('text', <String, String>{'text': text, 'subject': 'Arrowtile'})) ?? false;
    } catch (_) {
      return false;
    }
  }
}
