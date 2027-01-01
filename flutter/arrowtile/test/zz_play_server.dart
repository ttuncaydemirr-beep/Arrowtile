// TEST (ana dala girmez): bellekte Play Games taklidi. Play gibi davranır: oyuncu başına EN YÜKSEK değeri tutar; haftalık görünüm
// yalnız o haftanın gönderimlerini sayar. Gerçek tablolara dokunmaz. Kuralları oyunun kodundan BAĞIMSIZ yazılmıştır.
import 'package:arrowtile/services/play_games_service.dart';

/// Haftanın sıra numarası (Pazar 07:00 UTC başlar) — lbWeekStart kullanılmaz.
int zzWeek(DateTime t) => t.toUtc().difference(DateTime.utc(2024, 1, 7, 7)).inMilliseconds ~/ const Duration(days: 7).inMilliseconds;

/// Kural metninden: 5 kolay 100, 5 orta 150, 5 zor 200, 5 aşırı zor 300; × yıldız. Tekrarda yalnız fark; rahat modda yarısı.
int zzBase(int id) => const <int>[100, 150, 200, 300][((id - 1) % 20) ~/ 5];
int zzPts(int id, int prev, int stars, bool relaxed) {
  if (stars <= prev) return 0;
  final int p = zzBase(id) * (stars - prev);
  return relaxed ? p ~/ 2 : p;
}

class ZzPlay implements PlayGamesApi {
  ZzPlay(this.clock, {this.others = const <String, int>{}});
  final DateTime Function() clock;
  final Map<String, int> others;
  bool online = true;
  bool auth = true;
  PgPlayer me = const PgPlayer('zz-1', 'DenemeOyuncu');
  final Map<String, int> best = <String, int>{}; // tablo|aralık|oyuncu → en yüksek
  final List<(String, int)> log = <(String, int)>[];

  int value(String board, {LbSpan span = LbSpan.allTime, String? id}) =>
      best['$board|${span == LbSpan.week ? 'w${zzWeek(clock())}' : 'all'}|${id ?? me.id}'] ?? 0;

  @override
  Future<bool> isAuthenticated() async => auth;
  @override
  Future<bool> signIn() async => auth = true;
  @override
  Future<PgPlayer?> player() async => auth ? me : null;
  @override
  Future<bool> submit(String board, int v) async {
    if (!online) return false;
    log.add((board, v));
    for (final String s in <String>['w${zzWeek(clock())}', 'all']) {
      final String k = '$board|$s|${me.id}';
      if (v > (best[k] ?? 0)) best[k] = v;
    }
    return true;
  }

  List<LbRow> _rows(String board, LbSpan span) {
    final List<(String, String, int)> l = <(String, String, int)>[
      for (final MapEntry<String, int> e in others.entries) ('x-${e.key}', e.key, e.value),
      if (value(board, span: span) > 0) (me.id, me.name, value(board, span: span)),
    ]..sort(((String, String, int) a, (String, String, int) b) => b.$3.compareTo(a.$3));
    return <LbRow>[for (int i = 0; i < l.length; i++) LbRow(i + 1, l[i].$2, l[i].$3, l[i].$1)];
  }

  @override
  Future<List<LbRow>?> top(String board, LbSpan span, int max) async => online ? _rows(board, span).take(max).toList() : null;
  @override
  Future<LbMine?> mine(String board, LbSpan span) async {
    if (!online) throw StateError('ağ yok');
    for (final LbRow r in _rows(board, span)) {
      if (r.id == me.id) return LbMine(r.rank, r.value);
    }
    return null;
  }

  @override
  Future<LbFriendsResult> friendsTop(String b, LbSpan s, int m) async => const LbFriendsResult(LbFriendsStatus.failed);
  @override
  Future<LbMine?> friendsMine(String b, LbSpan s) async => null;
}
