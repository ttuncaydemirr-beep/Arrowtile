// Arrowtile — leaderboard_controller.dart: Faz B (1.4.0) sıralama durumu ve Play Games ile eşitleme (docs/31 kararlar 1–14).
// Kurallar core/leaderboard.dart'ta (saf Dart); burası kalıcılık (SaveStore, ayrı anahtar) + PlayGamesApi çağrılarını bağlar.
//
// Gizlilik akışı (karar 10, 13):
//  - Katılmamış oyuncu: yalnızca "Play Games hazır mı?" (evet/hayır) sorulur; ad/kimlik okunmaz, puan gönderilmez.
//  - "Sıralamaya katıl": gerekirse giriş penceresi → oyuncu okunur → kimliğin tuzlu özeti saklanır → puanlar gönderilir.
//  - Daha önce katılmış oyuncu: açılışta kimlik yalnızca özet karşılaştırması için okunur. Farklı hesap → gönderim durur,
//    oyuncuya sorulur ("Farklı bir Play Games hesabı").
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/leaderboard.dart';
import '../services/play_games_service.dart';
import '../services/save_store.dart';

/// Sıralama ekranındaki görünüm.
enum LbKind { week, all, level }

class LbBoard {
  final List<LbRow> rows;
  final LbMine? mine;

  /// [rows] içinde oyuncunun kendi satırı (yoksa null). Vurgu ve "⋯ + kendi satırın" bu indeksle seçilir (1.4.3: çift satır olmasın).
  final int? meIndex;

  /// Play'e "kendi puanım" sorusu hata / zaman aşımıyla döndü (1.4.3): bu durumda "profil gizli" açıklaması gösterilmez.
  final bool mineFailed;
  const LbBoard(this.rows, this.mine, [this.meIndex, this.mineFailed = false]);
}

/// "Senin sıran" kartında Play kendi puanını vermediğinde (mine == null) gösterilecek açıklama (1.4.3).
enum LbMissing {
  /// açıklama gerekmez (Play sırayı verdi ya da henüz puan yok)
  none,

  /// puan Play Games'e henüz ulaşmadı: gönderim bekliyor ya da son gönderim başarısız → "Tekrar dene"
  notSent,

  /// gönderim başarılı ama Play sıra vermiyor: büyük olasılıkla Play Games profili herkese açık değil → "Nasıl açılır?"
  hidden,
}

/// 1.4.3: Play'in "kendi puanın" yanıtı ([mine], getPlayerScoreObject) önbellekten eski gelebilir; tablo satırları ise zorla
/// yenilenir. Oyuncu listede varsa kart değeri listedeki satırdan alınır (ikisi farklıysa büyük olan) ve satır bir kez gösterilir.
/// Eşleşme: satırda Play oyuncu kimliği varsa yalnızca kimlikle ([playerId]; aynı adlı başka oyuncu "Sen" sayılmaz); kimlik yoksa
/// ad = Play Games adı ([playerName]). Birden çok aday varsa [mine] ile aynı sıradaki seçilir. Kimlik yalnızca bellekte kullanılır.
LbBoard lbResolveBoard(List<LbRow> rows, LbMine? mine, String? playerName, {String? playerId, bool mineFailed = false}) {
  int? idx;
  bool isMe(LbRow r) {
    final String? id = r.id;
    if (id != null && id.isNotEmpty && playerId != null && playerId.isNotEmpty) return id == playerId;
    return playerName != null && playerName.isNotEmpty && r.name == playerName;
  }

  {
    final List<int> named = <int>[
      for (int i = 0; i < rows.length; i++)
        if (isMe(rows[i])) i,
    ];
    if (mine != null) {
      for (final int i in named) {
        if (rows[i].rank == mine.rank) {
          idx = i;
          break;
        }
      }
    }
    // adla tek eşleşme: önbellekteki eski sıra/değer listedekinden farklı olsa da oyuncunun kendisidir
    if (idx == null && named.length == 1) idx = named.first;
  }
  if (idx == null) return LbBoard(rows, mine, null, mineFailed);
  final LbRow r = rows[idx];
  final int value = mine != null && mine.value > r.value ? mine.value : r.value;
  return LbBoard(rows, LbMine(r.rank, value), idx, mineFailed);
}

class LeaderboardController extends ChangeNotifier {
  LeaderboardController({required this.store, required this.api, required this.stars, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    st = store.loadLb();
    st.ensureInit(stars());
    st.rollWeek(_clock());
    _persist();
  }

  final SaveStore store;
  final PlayGamesApi api;

  /// Güncel yıldızlar (AppController.save.stars).
  final Map<int, int> Function() stars;
  final DateTime Function() _clock;

  late LbState st;

  /// Play Games'te oturum açık mı (sessiz giriş ya da katılma sırasında giriş). Oyuncu bilgisi içermez.
  bool ready = false;

  /// Katılmış oyuncunun Play Games adı (yalnızca bellekte).
  String? playerName;

  /// Farklı bir Play Games hesabı algılandı: o hesabın adı (oyuncuya sorulacak). Bu sırada puan gönderilmez.
  String? changedName;
  String? _changedHash;
  String? _changedId;

  /// Katılmış ve doğrulanmış oyuncunun Play kimliği (1.4.3: listede kendi satırını bulmak için; yalnızca bellekte, kaydedilmez/loglanmaz).
  String? _playerId;

  /// Son gönderim / tablo yüklemesi başarısız oldu (internet yok vb.).
  bool offline = false;

  /// Son puan gönderimi başarısız oldu (1.4.3: kartta gösterilir; tablo yüklemesi başarılı olsa da silinmez).
  bool sendFailed = false;
  bool busy = false;
  final Map<LbKind, LbBoard> boards = <LbKind, LbBoard>{};
  Future<void>? _flushRun; // süren gönderim: tablo yüklemesi bunun bitmesini bekler (1.4.3 yarış düzeltmesi)
  /// Ekranın açık sekmesi: gönderim bitince bu tablo yeniden yüklenir (1.4.3).
  LbKind? viewKind;
  int _boardGen = 0;
  final Map<LbKind, Future<void>> _loading = <LbKind, Future<void>>{}; // süren tablo yüklemeleri (aynı sekme iki kez yüklenmez)
  int _awardGen = 0; // her yeni puanda artar: gönderim sürerken gelen puan kaybolmasın
  bool _started = false;

  bool get joined => st.joined;
  DateTime now() => _clock();

  int get weekPts {
    st.rollWeek(_clock());
    return st.weekPts;
  }

  int get total => st.total;
  int get best => lbBestLevel(stars());

  /// Görünümdeki yerel değer (çevrimdışı kart / kendi satırı yedeği).
  int localValue(LbKind k) => switch (k) { LbKind.week => weekPts, LbKind.all => total, LbKind.level => best };

  void _persist() => store.saveLb(st);

  /// Uygulama açıldıktan sonra (startServices) bir kez.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    await refresh();
  }

  /// Play Games durumunu yeniden sorar; katılmışsa hesabı doğrular ve bekleyenleri gönderir. (Açılış, uygulamaya dönüş, ekrana giriş.)
  Future<void> refresh() async {
    ready = await api.isAuthenticated();
    // katılmış oyuncuda her dönüşte hesap yeniden doğrulanır: arka planda Play Games hesabı değiştiyse kuyruk yeni hesaba gitmesin (karar 13)
    if (st.joined && ready && changedName == null) await _verifyAccount();
    notifyListeners();
    await flush();
  }

  Future<void> _verifyAccount() async {
    final PgPlayer? p = await api.player();
    if (p == null) {
      // hesap okunamadı (hata / zaman aşımı): doğrulanmamış sayılır, gönderim durur (karar 13: doğrulanmadan gönderme)
      playerName = null;
      _playerId = null;
      return;
    }
    final String h = lbAccountHash(st.salt, p.id);
    if (h == st.acct) {
      playerName = p.name;
      _playerId = p.id;
    } else {
      playerName = null;
      _playerId = null;
      changedName = p.name;
      _changedHash = h;
      _changedId = p.id;
    }
  }

  /// "Sıralamaya katıl" (karar 10). Gerekirse Play Games giriş penceresi açılır. Başarılıysa true.
  Future<bool> join() async {
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      if (!ready) {
        if (!await api.signIn()) return false;
        ready = true;
      }
      final PgPlayer? p = await api.player();
      if (p == null) return false;
      final String h = lbAccountHash(st.salt, p.id);
      if (st.acct != null && st.acct != h) {
        // daha önce başka hesapla katılmış (ör. yedekten dönüş): sessizce geçilmez, oyuncuya sorulur (karar 13)
        changedName = p.name;
        _changedHash = h;
        _changedId = p.id;
        return false;
      }
      st
        ..acct = h
        ..joined = true
        ..dirty = true
        ..dirtyWeek = st.weekKey;
      playerName = p.name;
      _playerId = p.id;
      changedName = null;
      _changedHash = null;
      _changedId = null;
      boards.clear();
      _persist();
      unawaited(flush()); // başarılı gönderim sonrası açık sekme yeniden yüklenir (_reloadAfterSend)
      return true;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// "Sıralamadan ayrıl" (karar 12): gönderim durur; daha önce gönderilenler Play Games'te kalır. Yerel puanlar korunur.
  void leave() {
    st
      ..joined = false
      ..acct = null;
    playerName = null;
    _playerId = null;
    changedName = null;
    _changedHash = null;
    _changedId = null;
    sendFailed = false;
    boards.clear();
    _persist();
    notifyListeners();
  }

  /// "Farklı bir Play Games hesabı" → "Evet, katıl": yeni hesapla devam, puanlar ona gönderilir.
  void acceptChangedAccount() {
    final String? h = _changedHash;
    if (h == null) return;
    st
      ..acct = h
      ..joined = true
      ..dirty = true
      ..dirtyWeek = st.weekKey;
    playerName = changedName;
    _playerId = _changedId;
    changedName = null;
    _changedHash = null;
    _changedId = null;
    boards.clear();
    _persist();
    notifyListeners();
    unawaited(flush());
  }

  /// 1.4.3 yarış düzeltmesi: her başarılı gönderimden sonra (katıl, hesap kabulü, Yeniden dene, uygulamaya dönüş, seviye sonu)
  /// önbellekteki tablolar atılır ve açık sekme yeniden yüklenir; eskiden liste gönderimden önce yüklenip önbellekte kalıyordu.
  /// Gönderimin içinden beklenmez (yükleme gönderimi bekler: kilitlenmesin).
  void _reloadAfterSend() {
    if (!st.joined) return;
    _boardGen++; // sürmekte olan eski yüklemenin sonucu atılır
    boards.clear();
    _loading.clear();
    notifyListeners();
    final LbKind? k = viewKind;
    if (k != null) unawaited(loadBoard(k));
  }

  /// Kart açıklaması (1.4.3): son gönderim başarısızsa her zaman "henüz ulaşmadı" (Play eski bir puan gösterse de); Play kendi
  /// puanını vermediyse ve yerelde puan varsa neden görünmediği. "Profil gizli" yalnızca Play'in yanıtı hatasızsa.
  LbMissing missingReason(LbKind k) {
    final LbBoard? b = boards[k];
    if (b == null || localValue(k) <= 0) return LbMissing.none;
    if (sendFailed) return LbMissing.notSent;
    if (b.mine != null) return LbMissing.none;
    if (lbPlan(st, best, _clock()).isNotEmpty) return LbMissing.notSent;
    return b.mineFailed ? LbMissing.none : LbMissing.hidden;
  }

  /// "Farklı bir Play Games hesabı" → "Şimdi değil": seçim sıfırlanır, kuyruk o hesaba gönderilmez (karar 13).
  void declineChangedAccount() {
    st
      ..joined = false
      ..acct = null
      ..dirty = false
      ..dirtyWeek = null;
    changedName = null;
    _changedHash = null;
    _changedId = null;
    sendFailed = false;
    boards.clear();
    _persist();
    notifyListeners();
  }

  /// Seviye sonu (yalnızca normal seviyeler; günlük bulmaca çağırmaz — karar 7). Kazanılan puanı döndürür.
  int award(int id, int prevStars, int stars, bool relaxed) {
    final int pts = lbLevelDelta(id, prevStars, stars, relaxed);
    st.award(pts, _clock());
    if (pts > 0) _awardGen++;
    _persist();
    if (pts > 0) {
      boards.clear();
      unawaited(flush());
    }
    return pts;
  }

  /// Bekleyen puanları gönderir (katılmış + oturum açık + hesap doğru ise). İnternet yoksa sonra yeniden denenir.
  /// Gönderim sürüyorsa aynı gönderimin bitmesi beklenir.
  Future<void> flush() {
    final Future<void>? running = _flushRun;
    if (running != null) return running;
    late final Future<void> done;
    done = _flush().then(
      (bool sent) {
        if (identical(_flushRun, done)) _flushRun = null;
        if (sent) _reloadAfterSend();
      },
      onError: (Object e, StackTrace trace) {
        if (identical(_flushRun, done)) _flushRun = null;
        Error.throwWithStackTrace(e, trace);
      },
    );
    _flushRun = done;
    return done;
  }

  /// Bir şey gönderildiyse ve hepsi başarılıysa true.
  Future<bool> _flush() async {
    // hesap bu oturumda doğrulanmadan (playerName) hiçbir şey gönderilmez: yedekten dönüşte başka hesaba gitmesin (karar 13)
    if (!st.joined || !ready || changedName != null || playerName == null) return false;
    final List<LbSubmission> plan = lbPlan(st, best, _clock());
    if (plan.isEmpty) {
      // gönderilecek bir şey kalmadı: eski başarısızlık artık geçerli değil
      if (sendFailed) {
        sendFailed = false;
        notifyListeners();
      }
      return false;
    }
    final int gen = _awardGen;
    bool ok = true;
    for (final LbSubmission s in plan) {
      if (!await api.submit(s.board, s.value)) {
        ok = false;
        break;
      }
    }
    // gönderim sürerken yeni puan geldiyse bekleyen işaret kalır, aşağıda yeniden gönderilir
    if (ok && st.joined && gen == _awardGen) {
      st
        ..dirty = false
        ..dirtyWeek = null;
    }
    offline = !ok;
    sendFailed = !ok;
    _persist();
    notifyListeners();
    if (ok && gen != _awardGen) await _flush();
    return ok;
  }

  /// Tablo verisini yükler (ilk 20 + kendi sıran). Katılmamış / oturum yoksa bir şey yapmaz.
  Future<void> loadBoard(LbKind k) async {
    viewKind = k;
    if (!st.joined || !ready || changedName != null) return;
    // gönderim sürüyorsa önce bitsin: yoksa liste oyuncunun yeni puanı olmadan yüklenip önbelleğe alınır (1.4.3)
    final Future<void>? running = _flushRun;
    if (running != null) await running;
    if (!st.joined || !ready || changedName != null) return;
    final Future<void>? same = _loading[k];
    if (same != null) return same;
    final Future<void> f = _loadBoard(k);
    _loading[k] = f;
    try {
      await f;
    } finally {
      if (identical(_loading[k], f)) _loading.remove(k);
    }
  }

  Future<void> _loadBoard(LbKind k) async {
    final int gen = _boardGen;
    final String board = switch (k) { LbKind.week => kLbWeekly, LbKind.all => kLbTotal, LbKind.level => kLbBest };
    final LbSpan span = k == LbKind.week ? LbSpan.week : LbSpan.allTime;
    final List<LbRow>? rows = await api.top(board, span, 20);
    if (gen != _boardGen) return;
    if (rows == null) {
      offline = true;
      notifyListeners();
      return;
    }
    LbMine? mine;
    bool mineFailed = false;
    try {
      mine = await api.mine(board, span);
    } catch (_) {
      mineFailed = true; // geçici hata: "profil gizli" sanılmasın
    }
    if (gen != _boardGen) return;
    offline = false;
    boards[k] = lbResolveBoard(rows, mine, playerName, playerId: _playerId, mineFailed: mineFailed);
    notifyListeners();
  }

  /// "İlerlemeyi sıfırla" sonrası (AppController.resetAll).
  void onProgressReset() {
    st.onProgressReset(_clock());
    boards.clear();
    _persist();
    notifyListeners();
  }

  /// Yedek kodu içe aktarıldıktan sonra (AppController.importBackup).
  void onBackupImported() {
    st.onBackupImported(stars());
    _awardGen++; // gönderim sürerken içe aktarılırsa yeni toplam da gönderilsin
    _persist();
    notifyListeners();
    unawaited(flush());
  }
}
