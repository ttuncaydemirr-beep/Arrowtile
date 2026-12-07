// Arrowtile — banner_policy.dart: banner yerleştirmelerinin uzaktan aç/kapa anahtarı + kontrol grubu (1.2.1, docs/27). Saf Dart.
// 1.4.0 (CEO kararı 7 Aralık 2026): banner deneyi bitti, herkese banner → koddaki kontrol grubu varsayılanı %0.
//
// Parametreler (Firebase Remote Config; yapılandırma/bağlantı yoksa koddaki varsayılanlar geçerlidir):
//   banner_menu_enabled (bool, true)   — ana menü banner'ı
//   banner_map_enabled  (bool, true)   — harita banner'ı
//   banner_leaderboard_enabled (bool, true) — 1.4.0: Sıralama ekranı banner'ı (kontrol grubu kovası aynı)
//   banner_holdout_pct  (int, 0)       — kontrol grubu yüzdesi (0..100): bu gruptakiler HİÇ banner görmez
// Grup kurulum başına SABİTTİR: ilk açılışta 0..99 arası rastgele bir kova üretilip kalıcı yazılır (SaveStore, `arrowtile.bb.v1`);
// kova < yüzde ise "holdout". Geçiş/ödüllü reklam kuralları bu sınıftan ETKİLENMEZ (yalnızca banner).
// Değerler oturum boyunca değişmez: Remote Config değerleri yalnızca açılışta etkinleştirilir (bkz. services/remote_flags_firebase.dart),
// böylece oyuncu menüdeyken yerleşim kaymaz.
import 'ads_rules.dart' show AdScreen;

/// Uzaktan ayar kaynağı (Firebase Remote Config ya da varsayılanlar). Eksik anahtarda [fallback] döner.
abstract class RemoteFlags {
  const RemoteFlags();
  bool getBool(String key, bool fallback);
  int getInt(String key, int fallback);

  /// Tanılama için: 'default' (Firebase yok / değer gelmedi) | 'remote' (Remote Config etkin değer verdi) | 'static'.
  String get source;
}

/// Koddaki varsayılanlar (Firebase yapılandırması yoksa, CI/debug, testler).
class DefaultRemoteFlags extends RemoteFlags {
  const DefaultRemoteFlags();
  @override
  bool getBool(String key, bool fallback) => fallback;
  @override
  int getInt(String key, int fallback) => fallback;
  @override
  String get source => 'default';
}

/// Testler / sabit değerler için.
class StaticRemoteFlags extends RemoteFlags {
  final Map<String, Object> values;
  const StaticRemoteFlags(this.values);
  @override
  bool getBool(String key, bool fallback) {
    final Object? v = values[key];
    return v is bool ? v : fallback;
  }

  @override
  int getInt(String key, int fallback) {
    final Object? v = values[key];
    return v is int ? v : fallback;
  }

  @override
  String get source => 'static';
}

const String kRcBannerMenu = 'banner_menu_enabled';
const String kRcBannerMap = 'banner_map_enabled';
const String kRcBannerLeaderboard = 'banner_leaderboard_enabled';
const String kRcBannerHoldoutPct = 'banner_holdout_pct';

/// Koddaki varsayılanlar (docs/27 §A6).
const bool kDefaultBannerMenu = true;
const bool kDefaultBannerMap = true;
const bool kDefaultBannerLeaderboard = true;
const int kDefaultBannerHoldoutPct = 0; // 1.4.0: 50 → 0 (Firebase'e ulaşamayan cihazlar da banner görür)

/// Remote Config `setDefaults` için (Firebase konsolunda parametre olmasa da aynı değerler).
const Map<String, Object> kRemoteDefaults = <String, Object>{
  kRcBannerMenu: kDefaultBannerMenu,
  kRcBannerMap: kDefaultBannerMap,
  kRcBannerLeaderboard: kDefaultBannerLeaderboard,
  kRcBannerHoldoutPct: kDefaultBannerHoldoutPct,
};

class BannerPolicy {
  final bool menuEnabled;
  final bool mapEnabled;

  /// 1.4.0: Sıralama ekranı.
  final bool leaderboardEnabled;

  /// 0..100 (kırpılmış).
  final int holdoutPct;

  /// Kurulum kovası 0..99.
  final int bucket;

  /// Ayarların kaynağı (tanılama): default | remote | static.
  final String source;

  const BannerPolicy({
    required this.menuEnabled,
    required this.mapEnabled,
    this.leaderboardEnabled = kDefaultBannerLeaderboard,
    required this.holdoutPct,
    required this.bucket,
    this.source = 'default',
  });

  /// Kısıt yok (tüm yerleştirmeler açık, kontrol grubu yok). [Monetization] varsayılanı; testler.
  static const BannerPolicy allOn = BannerPolicy(menuEnabled: true, mapEnabled: true, leaderboardEnabled: true, holdoutPct: 0, bucket: 99, source: 'static');

  factory BannerPolicy.from(RemoteFlags f, int bucket) {
    int pct = kDefaultBannerHoldoutPct;
    try {
      pct = f.getInt(kRcBannerHoldoutPct, kDefaultBannerHoldoutPct);
    } catch (_) {}
    bool menu = kDefaultBannerMenu, map = kDefaultBannerMap, board = kDefaultBannerLeaderboard;
    try {
      menu = f.getBool(kRcBannerMenu, kDefaultBannerMenu);
      map = f.getBool(kRcBannerMap, kDefaultBannerMap);
      board = f.getBool(kRcBannerLeaderboard, kDefaultBannerLeaderboard);
    } catch (_) {}
    return BannerPolicy(
      menuEnabled: menu,
      mapEnabled: map,
      leaderboardEnabled: board,
      holdoutPct: pct.clamp(0, 100).toInt(),
      bucket: bucket.clamp(0, 99).toInt(),
      source: f.source,
    );
  }

  /// Kontrol grubunda mı (hiç banner görmez)?
  bool get holdout => bucket < holdoutPct;

  /// Analiz kullanıcı özelliği `banner_group`: holdout | banner.
  String get group => holdout ? 'holdout' : 'banner';

  /// Bu yerleştirmede banner'a izin var mı (kontrol grubu + uzaktan anahtar)? Reklamsız satın alma ayrıca bakılır.
  bool allows(AdScreen s) {
    if (holdout) return false;
    switch (s) {
      case AdScreen.menu:
        return menuEnabled;
      case AdScreen.map:
        return mapEnabled;
      case AdScreen.leaderboard:
        return leaderboardEnabled;
      default:
        return false;
    }
  }

  /// Tanılama ekranı satırı.
  Map<String, Object?> toDiag() => <String, Object?>{
        'banner_group': group,
        'banner_bucket': bucket,
        'banner_holdout_pct': holdoutPct,
        'banner_menu': menuEnabled,
        'banner_map': mapEnabled,
        'banner_leaderboard': leaderboardEnabled,
        'banner_cfg': source,
      };
}
