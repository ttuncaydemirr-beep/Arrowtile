// Arrowtile — leaderboard.dart: Faz B (1.4.0) sıralama puanı, Play Games haftası, yerel sıralama durumu ve gönderim planı.
// Saf Dart (Flutter/eklenti yok) → birim testleriyle denetlenir. Kararlar: docs/31 (1–14).
//
// - Puan = kademe tabanı × yıldız (Kolay 100, Orta 150, Zor 200, Aşırı zor 300) — karar 2.
// - Tekrar oynamada yalnızca fark; rahat modda farkın yarısı (aşağı yuvarlanır) — kararlar 6, 8. Günlük bulmaca puan vermez — karar 7.
// - Hafta sınırı Play Games ile aynı: Pazar 07:00 UTC (Cumartesi→Pazar gece yarısı, sabit UTC-7) — karar 11.
// - Play Games tablosu oyuncunun gönderdiği EN YÜKSEK tek değeri tutar; bu yüzden yerelde biriken toplamlar gönderilir (docs/31 §2).
// - İnternetsiz kuyruk: gönderilmemiş değişiklik + o değişikliğin hafta etiketi; hafta geçtiyse haftalık puan gönderilmez — karar 13.
// - Oyuncu kimliği saklanmaz; yalnızca kurulum tuzuyla tek yönlü özeti (SHA-256) — karar 13.
//
// Kayıt: ana kayıttan (arrowtile.save.v1, web ile ortak şema, yedek kodu) AYRI anahtar `arrowtile.lb.v1` (services/save_store.dart).
// Böylece ana kayıt biçimi DEĞİŞMEZ; eski kayıtlar olduğu gibi açılır. Yıldızlar/ilerleme bu dosyada hiçbir zaman değiştirilmez.
import 'dart:convert';

import 'package:crypto/crypto.dart' show sha256;

import 'levelgen.dart' show tierOf;

/// Kademe başına yıldız puanı (karar 2; web önizleme LB.BASE ile aynı).
const Map<String, int> kLbBase = <String, int>{'easy': 100, 'medium': 150, 'hard': 200, 'extreme': 300};

/// Play Console'daki tablolar (docs/33 "Kurulum sonucu"; gizli değildir).
const String kLbWeekly = 'CgkIm9nP_ssBEAIQAw'; // Haftalık puan (sınır 1–5.000.000)
const String kLbTotal = 'CgkIm9nP_ssBEAIQBA'; // Toplam puan (sınır 1–200.000.000)
const String kLbBest = 'CgkIm9nP_ssBEAIQBQ'; // En yüksek seviye (sınır 1–999.999)

/// Play Console'daki hile koruması üst sınırları (sahip onayı, docs/31 §2). Bu sınırların üstündeki değer gönderilmez
/// (Play zaten gizler; gereksiz istek yapılmaz).
const int kLbMaxWeekly = 5000000;
const int kLbMaxTotal = 200000000;
const int kLbMaxBest = 999999;

/// Mağaza bağlantısı (davet mesajı; karar 4).
const String kStoreUrl = 'https://play.google.com/store/apps/details?id=com.arrowtile.puzzle';

/// Bir seviyenin [stars] yıldızlı puanı.
int lbPoints(int id, int stars) => (kLbBase[tierOf(id)] ?? 100) * stars.clamp(0, 3);

/// Seviye sonu kazanılan sıralama puanı: yalnızca yıldız artışının farkı; rahat modda yarısı (aşağı yuvarlanır).
int lbLevelDelta(int id, int prevStars, int stars, bool relaxed) {
  if (stars <= prevStars) return 0;
  final int d = lbPoints(id, stars) - lbPoints(id, prevStars);
  return relaxed ? d ~/ 2 : d;
}

/// Mevcut yıldızlardan geçmiş toplam puan. Kayıt rahat modu seviye başına tutmadığı için TAM puan sayılır (docs/31 §2).
int lbHistoricalTotal(Map<int, int> stars) {
  int n = 0;
  stars.forEach((int id, int s) {
    if (id >= 1 && s >= 1) n += lbPoints(id, s);
  });
  return n;
}

/// Bitirilen (en az 1 yıldızlı) en yüksek seviye no; hiç yoksa 0.
int lbBestLevel(Map<int, int> stars) {
  int b = 0;
  stars.forEach((int id, int s) {
    if (s >= 1 && id > b) b = id;
  });
  return b;
}

// ---------------------------------------------------------------- Play Games haftası (Pazar 07:00 UTC)

/// [now] anının içinde bulunduğu Play Games haftasının başlangıcı (UTC): son Pazar 07:00 UTC (dahil).
DateTime lbWeekStart(DateTime now) {
  final DateTime t = now.toUtc().subtract(const Duration(hours: 7)); // UTC-7 "duvar saati" (yaz saati yok)
  final int back = t.weekday % 7; // Pazar=7 → 0, Pazartesi=1 → 1 … Cumartesi=6 → 6
  final DateTime sunday = DateTime.utc(t.year, t.month, t.day).subtract(Duration(days: back));
  return sunday.add(const Duration(hours: 7));
}

/// Hafta etiketi: haftanın başladığı Pazar (UTC-7 takvimi) "yyyy-aa-gg".
String lbWeekKey(DateTime now) {
  final DateTime s = lbWeekStart(now).subtract(const Duration(hours: 7));
  String two(int v) => v < 10 ? '0$v' : '$v';
  return '${s.year}-${two(s.month)}-${two(s.day)}';
}

/// Yeni haftaya kalan süre, karar 11'deki üç biçimden biriyle: (d, h, m). Kural: 1 gün ve üstü → gün + saat (m = null);
/// 1 günden az → saat + dakika (d = null); 1 saatten az → yalnız dakika (d, h = null). Dakika yukarı yuvarlanır (en az 1).
class WeekCountdown {
  final int? d;
  final int? h;
  final int? m;
  const WeekCountdown(this.d, this.h, this.m);
  @override
  String toString() => 'WeekCountdown($d, $h, $m)';
}

WeekCountdown lbWeekCountdown(DateTime now) {
  final DateTime next = lbWeekStart(now).add(const Duration(days: 7));
  final int secs = next.difference(now.toUtc()).inSeconds;
  int mins = (secs + 59) ~/ 60;
  if (mins < 1) mins = 1;
  if (mins >= 1440) return WeekCountdown(mins ~/ 1440, (mins % 1440) ~/ 60, null);
  if (mins >= 60) return WeekCountdown(null, mins ~/ 60, mins % 60);
  return WeekCountdown(null, null, mins);
}

// ---------------------------------------------------------------- hesap özeti

/// Oyuncu kimliğinin kurulum tuzuyla tek yönlü özeti (karar 13). Kimliğin kendisi hiçbir yere yazılmaz.
String lbAccountHash(String salt, String playerId) => sha256.convert(utf8.encode('arrowtile.lb|$salt|$playerId')).toString();

// ---------------------------------------------------------------- yerel durum

final RegExp _keyRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _hexRe = RegExp(r'^[0-9a-f]{16,128}$');
final RegExp _verRe = RegExp(r'^\d{1,3}\.\d{1,3}\.\d{1,3}$');

/// Kayıttaki gün etiketi (yerel takvim, "yyyy-aa-gg"): katılım / ret günü (karar 17c). Saat yazılmaz.
String lbDay(DateTime t) {
  String two(int v) => v < 10 ? '0$v' : '$v';
  return '${t.year.toString().padLeft(4, '0')}-${two(t.month)}-${two(t.day)}';
}

int _int(dynamic v, int max) {
  if (v is int) return v < 0 ? 0 : (v > max ? max : v);
  if (v is double && v.isFinite) return _int(v.floor(), max);
  return 0;
}

/// "seviye → yıldız" kaydı; bozuk girdiler atlanır.
Map<int, int> _starMap(dynamic v) {
  final Map<int, int> out = <int, int>{};
  if (v is! Map) return out;
  v.forEach((dynamic k, dynamic s) {
    final int? id = int.tryParse('$k');
    if (id != null && id >= 1 && id <= kLbMaxBest && s is int && s >= 1 && s <= 3) out[id] = s;
  });
  return out;
}

/// 1.5.2: cihaz saatinin açılışa göre konumu. [off] = duvar saati − açılıştan beri geçen süre (ms): zaman geçince DEĞİŞMEZ, yalnız
/// saat elle değiştirilince ya da telefon yeniden açılınca değişir. [boot] = açılış sayısı. Yalnız cihazda durur, gönderilmez.
class LbBoot {
  final int boot;
  final int off;
  const LbBoot(this.boot, this.off);

  /// Aynı açılış ve saat (ağ saatinin küçük düzeltmeleri için 10 dk pay).
  bool same(LbBoot o) => boot == o.boot && (off - o.off).abs() <= 10 * 60 * 1000;
  List<int> toJson() => <int>[boot, off];
  static LbBoot? from(dynamic v) => v is List && v.length == 2 && v[0] is int && v[1] is int ? LbBoot(v[0] as int, v[1] as int) : null;
}

/// 1.5.2: terk edilen haftanın puanı ([LbState.rollWeek]); saat eski hâline dönerse geri verilir.
class LbWeekStash {
  final String week;
  final int pts;
  final LbBoot boot;
  const LbWeekStash(this.week, this.pts, this.boot);
}

class LbState {
  /// Oyuncu "Sıralamaya katıl"a bastı mı (karar 10). false iken hiçbir puan gönderilmez, oyuncu adı/kimliği okunmaz.
  bool joined;

  /// Kurulum başına rastgele tuz (hex). Yedekle birlikte taşınır: yeni cihazda aynı hesap tanınır, başka hesap tanınmaz.
  String salt;

  /// Katılan hesabın özeti ([lbAccountHash]); katılmamışsa null.
  String? acct;

  /// Yerel geçmiş puan hesabı yapıldı mı (1.4.0'a ilk geçişte bir kez, mevcut yıldızlardan).
  bool init;

  /// Bu haftanın etiketi ve yerel haftalık puanı.
  String weekKey;
  int weekPts;

  /// Tüm zamanların yerel toplam puanı.
  int total;

  /// Gönderilmemiş değişiklik var mı + o değişikliğin hafta etiketi (karar 13: hafta geçtiyse haftalık gönderilmez).
  bool dirty;
  String? dirtyWeek;

  /// 1.4.1 (docs/43 karar 17): oyuncu sorudaki "Hayır, teşekkürler"i seçti, "Sıralamadan ayrıl" dedi ya da "Farklı bir Play
  /// Games hesabı" → "Şimdi değil" dedi. Yalnız elle katılım false yapar. [outAt]/[outVer]: o seçimin günü ve uygulama sürümü.
  bool optedOut;
  String? outAt;
  String? outVer;

  /// 1.4.1 (karar 17b): tek seferlik katılım sorusu ekranda göründü mü (göründüğü anda kaydedilir; kapatmak onay sayılmaz).
  bool asked;

  /// 1.4.1 (karar 17c): son katılımın günü ve uygulama sürümü (katılım kaydı). 1.4.0'da katılmış oyuncuda yok.
  String? joinedAt;
  String? joinedVer;

  /// 1.4.1 (karar 16a): Sıralama ekranında son seçilen grup Arkadaşlar mı (yalnız bir görünüm ayarı; arkadaş verisi DEĞİL).
  /// Eski kayıtta yok → false (Herkes).
  bool friendsTab;

  /// 1.4.5: yedek içe aktarınca geri düşen seviyelerde daha önce kazanılmış yıldızlar (seviye → yıldız). Aynı yıldızlar yeniden
  /// kazanılınca haftalık puan ikinci kez sayılmaz; toplam puan etkilenmez (zaten yıldızlardan hesaplanır).
  Map<int, int> credited;

  /// 1.5.2: bu haftada ilk ölçülen saat konumu (aynı açılışta) ve saat değişince kenara alınan hafta.
  LbBoot? weekBoot;
  LbWeekStash? stash;

  LbState({
    this.joined = false,
    required this.salt,
    this.acct,
    this.init = false,
    this.weekKey = '',
    this.weekPts = 0,
    this.total = 0,
    this.dirty = false,
    this.dirtyWeek,
    this.optedOut = false,
    this.outAt,
    this.outVer,
    this.asked = false,
    this.joinedAt,
    this.joinedVer,
    this.friendsTab = false,
    Map<int, int>? credited,
    this.weekBoot,
    this.stash,
  }) : credited = credited ?? <int, int>{};

  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': 1,
        'joined': joined,
        'salt': salt,
        if (acct != null) 'acct': acct,
        'init': init,
        'wk': weekKey,
        'wp': weekPts,
        'tot': total,
        'dirty': dirty,
        if (dirtyWeek != null) 'dwk': dirtyWeek,
        'out': optedOut,
        if (outAt != null) 'outAt': outAt,
        if (outVer != null) 'outVer': outVer,
        'asked': asked,
        if (joinedAt != null) 'joinedAt': joinedAt,
        if (joinedVer != null) 'joinedVer': joinedVer,
        'fr': friendsTab,
        if (credited.isNotEmpty) 'cr': <String, int>{for (final MapEntry<int, int> e in credited.entries) '${e.key}': e.value},
        if (weekBoot != null) 'wb': weekBoot!.toJson(),
        if (stash != null) 'ws': <dynamic>[stash!.week, stash!.pts, ...stash!.boot.toJson()],
      };

  /// Bozuk/eksik alanlar tek tek onarılır (oyun hiçbir zaman çökmez). [newSalt]: tuz yoksa/bozuksa kullanılacak yeni tuz.
  factory LbState.fromJson(dynamic raw, String Function() newSalt) {
    if (raw is! Map) return LbState(salt: newSalt());
    final dynamic salt = raw['salt'];
    final dynamic acct = raw['acct'];
    final dynamic wk = raw['wk'];
    final dynamic dwk = raw['dwk'];
    final bool validSalt = salt is String && _hexRe.hasMatch(salt);
    String? day(dynamic v) => (v is String && _keyRe.hasMatch(v)) ? v : null;
    String? ver(dynamic v) => (v is String && _verRe.hasMatch(v)) ? v : null;
    final LbState s = LbState(
      salt: validSalt ? salt : newSalt(),
      joined: raw['joined'] == true,
      acct: (validSalt && acct is String && _hexRe.hasMatch(acct)) ? acct : null,
      init: raw['init'] == true,
      weekKey: (wk is String && _keyRe.hasMatch(wk)) ? wk : '',
      weekPts: _int(raw['wp'], kLbMaxWeekly),
      total: _int(raw['tot'], kLbMaxTotal),
      dirty: raw['dirty'] == true,
      dirtyWeek: (dwk is String && _keyRe.hasMatch(dwk)) ? dwk : null,
      // 1.4.1 geçişi (karar 17c): 1.4.0 kaydında bu alanlar yok → ret kaydı yok, soru sorulmadı. Geliştirme dalındaki
      // autoShown/autoPend (karar 15, yayınlanmadı) okunursa yok sayılır ve bir sonraki kayıtta silinir.
      optedOut: raw['out'] == true,
      outAt: day(raw['outAt']),
      outVer: ver(raw['outVer']),
      asked: raw['asked'] == true,
      joinedAt: day(raw['joinedAt']),
      joinedVer: ver(raw['joinedVer']),
      friendsTab: raw['fr'] == true, // 1.4.1 karar 16a; eski kayıtta yok → Herkes
      credited: _starMap(raw['cr']),
    );
    s.weekBoot = LbBoot.from(raw['wb']);
    final dynamic ws = raw['ws'];
    if (ws is List && ws.length == 4 && ws[0] is String && _keyRe.hasMatch(ws[0] as String)) {
      final LbBoot? b = LbBoot.from(ws.sublist(2));
      if (b != null) s.stash = LbWeekStash(ws[0] as String, _int(ws[1], kLbMaxWeekly), b);
    }
    if (s.joined && s.acct == null) s.joined = false; // hesap özeti olmadan katılım geçersiz → yeniden sorulur
    return s;
  }

  /// Hafta değiştiyse yerel haftalık puanı sıfırla. Toplam puan ve yıldızlar etkilenmez.
  void rollWeek(DateTime now) {
    final String k = lbWeekKey(now);
    if (weekKey == k) return;
    final LbBoot? b = weekBoot;
    final LbWeekStash? st = stash;
    if (b != null) {
      // saat oynanmışken başka haftada kazanılan puan asıl haftanındır; olağan hafta geçişinde ise yalnız son hafta tutulur
      final bool detour = st != null && st.boot.boot == b.boot && !st.boot.same(b);
      stash = detour ? LbWeekStash(st.week, (st.pts + weekPts).clamp(0, kLbMaxWeekly), st.boot) : LbWeekStash(weekKey, weekPts, b);
    }
    weekKey = k;
    weekPts = 0;
    weekBoot = null;
  }

  /// 1.5.2: saat konumu ölçüldü (açılış, uygulamaya dönüş). Saat ileri/geri alınıp eski hâline getirildiyse o haftanın puanı geri
  /// verilir. Olağan hafta geçişinden sonra saati geri almak geçen haftanın puanını GETİRMEZ (konum farklıdır). Telefon arada yeniden
  /// açıldıysa ayırt edilemez, geri verilmez. Puan değiştiyse true.
  bool onBoot(LbBoot now, DateTime t) {
    rollWeek(t);
    final LbWeekStash? st = stash;
    bool back = false;
    if (st != null && st.week == weekKey && st.boot.same(now)) {
      stash = null;
      weekBoot = st.boot;
      if (st.pts > 0) {
        weekPts = (weekPts + st.pts).clamp(0, kLbMaxWeekly);
        back = true;
        if (joined) {
          dirty = true;
          dirtyWeek = weekKey;
        }
      }
    }
    // haftanın İLK konumu tutulur: saat aynı hafta içinde gün gün ileri alınıp geri getirilirse de tanınsın
    if (weekBoot == null || weekBoot!.boot != now.boot) weekBoot = now;
    return back;
  }

  /// 1.4.0'a ilk geçiş (veya durum kaydı yoksa): toplam = mevcut yıldızların tam puanı. Bir kez uygulanır.
  void ensureInit(Map<int, int> stars) {
    if (init) return;
    total = lbHistoricalTotal(stars).clamp(0, kLbMaxTotal);
    init = true;
    dirty = joined; // katılmamışsa gönderim kuyruğu oluşmaz (karar 17a); katılımda zaten işaretlenir
  }

  /// Seviye sonunda kazanılan [pts] puanı işler. [week]: haftalık puana eklenecek kısım (verilmezse [pts]).
  void award(int pts, DateTime now, {int? week}) {
    rollWeek(now);
    if (pts <= 0) return;
    weekPts = (weekPts + (week ?? pts)).clamp(0, kLbMaxWeekly);
    total = (total + pts).clamp(0, kLbMaxTotal);
    if (!joined) return; // yerel puan sürer, gönderim kuyruğu oluşmaz (karar 17a)
    dirty = true;
    dirtyWeek = weekKey;
  }

  /// "İlerlemeyi sıfırla" (oyuncunun kendi isteği): yerel puanlar sıfırlanır; böylece aynı seviyeleri yeniden oynamak sıralamada
  /// puanı şişirmez (Play zaten en yüksek değeri tutar). Katılım ve hesap özeti korunur.
  void onProgressReset(DateTime now) {
    rollWeek(now);
    weekPts = 0;
    total = 0;
    init = true;
    dirty = false;
    dirtyWeek = null;
    credited = <int, int>{};
    stash = null;
  }

  /// Yedek kodu içe aktarıldı: toplam, aktarılan yıldızlardan yeniden hesaplanır (geçmiş puan kuralıyla aynı).
  /// [before]: içe aktarmadan önceki yıldızlar; geri düşen seviyeler [credited]'a yazılır (1.4.5: haftalık puan iki kez sayılmasın).
  /// 1.5.2: [points] yedek kodundaki toplam puan (rahat modda yarım kazanılanlar tam sayılmasın). Kodda yoksa (eski kod) ve yıldızlar
  /// hiç değişmiyorsa toplam aynen kalır; yıldızlar değişiyorsa eskisi gibi tam puandan hesaplanır.
  void onBackupImported(Map<int, int> stars, {Map<int, int> before = const <int, int>{}, int? points}) {
    before.forEach((int id, int s) {
      final int v = s.clamp(0, 3);
      if (id >= 1 && v > (credited[id] ?? 0)) credited[id] = v;
    });
    credited.removeWhere((int id, int s) => s <= (stars[id] ?? 0));
    final int full = lbHistoricalTotal(stars).clamp(0, kLbMaxTotal);
    final bool same = init && stars.length == before.length && stars.entries.every((MapEntry<int, int> e) => before[e.key] == e.value);
    final int? p = points ?? (same ? total : null);
    total = p == null ? full : p.clamp((full + 1) ~/ 2, full); // en az yarısı: bütün seviyeler rahat modda
    init = true;
    dirty = joined;
  }
}

/// Bir tabloya gönderilecek değer.
class LbSubmission {
  final String board;
  final int value;
  const LbSubmission(this.board, this.value);
  @override
  bool operator ==(Object other) => other is LbSubmission && other.board == board && other.value == value;
  @override
  int get hashCode => Object.hash(board, value);
  @override
  String toString() => 'LbSubmission($board, $value)';
}

/// Gönderim planı (karar 13). Katılmamışsa ya da gönderilecek değişiklik yoksa boş. Haftalık puan yalnızca değişiklik BU haftaya
/// aitse gönderilir; toplam puan ve en yüksek seviye her zaman (değer > 0 ise). [best]: bitirilen en yüksek seviye.
List<LbSubmission> lbPlan(LbState s, int best, DateTime now) {
  if (!s.joined || !s.dirty) return const <LbSubmission>[];
  s.rollWeek(now);
  final List<LbSubmission> out = <LbSubmission>[];
  if (s.dirtyWeek == s.weekKey && s.weekPts > 0) out.add(LbSubmission(kLbWeekly, s.weekPts.clamp(1, kLbMaxWeekly)));
  if (s.total > 0) out.add(LbSubmission(kLbTotal, s.total.clamp(1, kLbMaxTotal)));
  if (best > 0) out.add(LbSubmission(kLbBest, best.clamp(1, kLbMaxBest)));
  return out;
}

/// Binlik ayırıcıyla sayı (Batı rakamı her dilde; docs/31 §5). tr/de/es/pt/id ".", en/ar ",", ru boşluk (bölünmez).
String lbFmt(int n, String lang) {
  final String sep = switch (lang) { 'en' || 'ar' => ',', 'ru' => ' ', _ => '.' };
  final String s = n.abs().toString();
  final StringBuffer b = StringBuffer(n < 0 ? '-' : '');
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(sep);
    b.write(s[i]);
  }
  return b.toString();
}
