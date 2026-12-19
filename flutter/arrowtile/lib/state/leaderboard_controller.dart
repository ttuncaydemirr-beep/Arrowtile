// Arrowtile — leaderboard_controller.dart: Faz B (1.4.0) sıralama durumu ve Play Games ile eşitleme (docs/31 kararlar 1–14).
// Kurallar core/leaderboard.dart'ta (saf Dart); burası kalıcılık (SaveStore, ayrı anahtar) + PlayGamesApi çağrılarını bağlar.
//
// Gizlilik akışı (karar 10, 13):
//  - Katılmamış oyuncu: yalnızca "Play Games hazır mı?" (evet/hayır) sorulur; ad/kimlik okunmaz, puan gönderilmez.
//  - "Sıralamaya katıl": gerekirse giriş penceresi → oyuncu okunur → kimliğin tuzlu özeti saklanır → puanlar gönderilir.
//  - Daha önce katılmış oyuncu: açılışta kimlik yalnızca özet karşılaştırması için okunur. Farklı hesap → gönderim durur,
//    oyuncuya sorulur ("Farklı bir Play Games hesabı").
//  - 1.4.1 otomatik katılım (karar 15): Play Games sessiz girişi başarılı (ready) + bu açılışta UMP bilgisi güncellendi ve
//    gizlilik seçenekleri durumu == notRequired + oyuncu kendisi ayrılmamış (optedOut=false) ise kendiliğinden katılır.
//    Otomatik yol signIn() ÇAĞIRMAZ (giriş penceresi açılmaz). Ardından ana menüde bir kez bilgi penceresi.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/leaderboard.dart';
import '../services/play_games_service.dart';
import '../services/save_store.dart';

/// Sıralama ekranındaki görünüm.
enum LbKind { week, all, level }

/// 1.4.1 karar 16a: Sıralama ekranının üst seçicisi.
enum LbGroup { everyone, friends }

/// 1.4.1 karar 16b: Google arkadaş listesi izni (YALNIZCA bellekte; bu açılışta öğrenilen). Pencere açmadan izin durumunu
/// öğrenen çağrı games_services 5.3.0'da yok → her açılışta [unknown] başlar ve önce bizim kart gösterilir.
enum LbFriendsAccess { unknown, granted, denied }

class LbBoard {
  final List<LbRow> rows;
  final LbMine? mine;
  const LbBoard(this.rows, this.mine);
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

  /// Son gönderim / tablo yüklemesi başarısız oldu (internet yok vb.).
  bool offline = false;
  bool busy = false;
  final Map<LbKind, LbBoard> boards = <LbKind, LbBoard>{};
  bool _flushing = false;
  int _awardGen = 0; // her yeni puanda artar: gönderim sürerken gelen puan kaybolmasın
  bool _started = false;

  /// 1.4.1 (karar 15d): bu açılıştaki UMP gizlilik seçenekleri durumu. Onay bilgisi güncellemesi bitene dek [LbPrivacy.unknown].
  LbPrivacy privacy = LbPrivacy.unknown;
  bool _autoBusy = false;

  /// Ana menü tek seferlik "Sıralamadasın!" penceresini göstermeli mi (karar 15b): otomatik katılım oldu, oyuncu hâlâ katılmış
  /// ve pencere daha önce gösterilmedi. Oyuncu pencereyi görmeden ayrılırsa false olur.
  bool get showAutoNotice => st.autoPending && st.joined && !st.autoShown;

  /// 1.4.1 karar 16: Arkadaşlar grubu. Tablolar YALNIZCA bellekte ve yalnız Sıralama ekranı açıkken tutulur ([clearFriends]);
  /// kayda, önbelleğe, loglara, Crashlytics'e/Analytics'e yazılmaz. Çevrimdışıysa son bilinen arkadaş tablosu GÖSTERİLMEZ.
  LbFriendsAccess friendsAccess = LbFriendsAccess.unknown;
  bool friendsBusy = false;
  bool friendsOffline = false;
  final Map<LbKind, LbBoard> friendBoards = <LbKind, LbBoard>{};
  int _friendsGen = 0; // clearFriends'te artar: ekrandan çıkarken süren yüklemenin sonucu bellekte kalmasın
  LbKind? _friendsNext; // yükleme sürerken istenen görünüm: bittiğinde sırayla yüklenir (aynı anda iki onay isteği olmasın)

  LbGroup get group => st.friendsTab ? LbGroup.friends : LbGroup.everyone;

  /// Üst seçici (karar 16a): son seçilen grup cihazda hatırlanır (yalnız görünüm ayarı). Arkadaş yüklemesi BAŞLATMAZ.
  void setGroup(LbGroup g) {
    final bool f = g == LbGroup.friends;
    if (st.friendsTab == f) return;
    st.friendsTab = f;
    _persist();
    notifyListeners();
  }

  /// Arkadaş tablosu (karar 16b). [ask]: oyuncu "Arkadaşlarımı göster" / "Yeniden dene"ye bastı → gerekirse Google'ın onay
  /// penceresi açılabilir. [ask] olmadan yalnızca bu açılışta izin zaten verilmişse yüklenir (sekme değişimi, ekrana giriş):
  /// sekmeye dokunmak, açılış ya da otomatik katılım onay penceresini AÇMAZ.
  Future<void> loadFriends(LbKind k, {bool ask = false}) async {
    if (!st.joined || !ready || changedName != null) return;
    if (friendsBusy) {
      // sürmekte olan yükleme (onay penceresi dahil) bitince sırayla; izin yoksa o zaman da yüklenmez (pencere açılmaz)
      _friendsNext = k;
      return;
    }
    if (!ask && friendsAccess != LbFriendsAccess.granted) return;
    final int gen = _friendsGen;
    friendsBusy = true;
    friendsOffline = false;
    notifyListeners();
    try {
      final String board = _boardOf(k);
      final LbSpan span = _spanOf(k);
      final LbFriendsResult r = await api.friendsTop(board, span, 20);
      if (!st.joined || changedName != null) return; // bu sırada ayrıldı / hesap değişti
      if (gen != _friendsGen) {
        // ekrandan çıkıldı: tablo bellekte tutulmaz; yalnız izin sonucu (kişisel veri değil) bu açılış için not edilir
        if (r.status == LbFriendsStatus.ok) friendsAccess = LbFriendsAccess.granted;
        if (r.status == LbFriendsStatus.denied) friendsAccess = LbFriendsAccess.denied;
        return;
      }
      switch (r.status) {
        case LbFriendsStatus.denied:
          // ret kaydedilmez (bellekte); oyuncu rahatsız edilmez, seçici Herkes'e kendiliğinden dönmez
          friendsAccess = LbFriendsAccess.denied;
          friendBoards.clear();
          _friendsNext = null;
          return;
        case LbFriendsStatus.failed:
          friendsOffline = true;
          friendBoards.clear(); // arkadaş tablosu önbelleğe alınmaz: çevrimdışı kartı gösterilir
          _friendsNext = null;
          return;
        case LbFriendsStatus.ok:
          friendsAccess = LbFriendsAccess.granted;
      }
      final LbMine? mine = await api.friendsMine(board, span);
      if (!st.joined || changedName != null || gen != _friendsGen) return;
      friendBoards[k] = LbBoard(r.rows, mine);
    } finally {
      friendsBusy = false;
      notifyListeners();
      // her çıkış yolunda (ekrandan çıkılıp yeniden girildiyse de) sıradaki görünüm yüklenir; izin yoksa pencere açılmaz
      final LbKind? next = _friendsNext;
      _friendsNext = null;
      if (next != null && friendBoards[next] == null) await loadFriends(next);
    }
  }

  /// Sıralama ekranından çıkınca / hesap değişince: arkadaş tabloları bellekten silinir.
  void clearFriends() {
    _friendsGen++;
    friendBoards.clear();
    friendsOffline = false;
    _friendsNext = null;
  }

  void _resetFriends() {
    clearFriends();
    friendsAccess = LbFriendsAccess.unknown; // başka hesap / yeniden katılım: izin yeniden sorulur
  }

  static String _boardOf(LbKind k) => switch (k) { LbKind.week => kLbWeekly, LbKind.all => kLbTotal, LbKind.level => kLbBest };
  static LbSpan _spanOf(LbKind k) => k == LbKind.week ? LbSpan.week : LbSpan.allTime;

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
    await tryAutoJoin();
    await flush();
  }

  /// UMP onay bilgisi bu açılışta güncellendi (FlutterAdsPlatform): durumu kaydeder, uygunsa otomatik katılımı dener.
  void onPrivacyRequirement(LbPrivacy p) {
    privacy = p;
    unawaited(tryAutoJoin());
  }

  /// 1.4.1 otomatik katılım (karar 15a). Yalnız: sessiz giriş başarılı ([ready]) + [privacy] == notRequired + katılmamış +
  /// kendisi ayrılmamış (optedOut=false) + bekleyen hesap sorusu yok. signIn() ÇAĞRILMAZ; `join` ile aynı kayıt yolu
  /// (hesap özeti `acct`, `dirty` ile mevcut toplam + en yüksek seviye gönderilir). optedOut'a dokunmaz. Katıldıysa true.
  Future<bool> tryAutoJoin() async {
    bool eligible() =>
        ready && privacy == LbPrivacy.notRequired && !st.joined && !st.optedOut && changedName == null && !busy;
    if (_autoBusy || !eligible()) return false;
    _autoBusy = true;
    try {
      final PgPlayer? p = await api.player();
      if (p == null || !eligible()) return false; // okunamadı ya da bu sırada durum değişti (elle katıldı / ayrıldı)
      final String h = lbAccountHash(st.salt, p.id);
      if (st.acct != null && st.acct != h) return false; // başka hesapla eski kayıt: sessizce geçilmez (karar 13)
      st
        ..acct = h
        ..joined = true
        ..dirty = true
        ..dirtyWeek = st.weekKey;
      playerName = p.name;
      st.autoPending = true; // kayda yazılır (karar 15b): menüye dönmeden kapatılsa da pencere sonra çıkar
      boards.clear();
      _persist();
      notifyListeners();
      unawaited(flush());
      return true;
    } finally {
      _autoBusy = false;
    }
  }

  /// Tek seferlik pencere gösterildi (karar 15b): bir daha gösterilmez (kayda yazılır).
  void markAutoShown() {
    st
      ..autoPending = false
      ..autoShown = true;
    _persist();
    notifyListeners();
  }

  Future<void> _verifyAccount() async {
    final PgPlayer? p = await api.player();
    if (p == null) {
      // hesap okunamadı (hata / zaman aşımı): doğrulanmamış sayılır, gönderim durur (karar 13: doğrulanmadan gönderme)
      playerName = null;
      return;
    }
    final String h = lbAccountHash(st.salt, p.id);
    if (h == st.acct) {
      playerName = p.name;
    } else {
      playerName = null;
      changedName = p.name;
      _changedHash = h;
      _resetFriends();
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
        return false;
      }
      st
        ..acct = h
        ..joined = true
        ..optedOut = false // elle katılım (karar 15c)
        ..dirty = true
        ..dirtyWeek = st.weekKey;
      playerName = p.name;
      changedName = null;
      _changedHash = null;
      boards.clear();
      _resetFriends();
      _persist();
      unawaited(flush());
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
      ..optedOut = true // ayrılan yeniden otomatik eklenmez (karar 15c)
      ..acct = null;
    st.autoPending = false; // pencere görülmeden ayrıldıysa gösterilmez (karar 15b)
    playerName = null;
    changedName = null;
    _changedHash = null;
    boards.clear();
    _resetFriends();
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
      ..optedOut = false // "Evet, katıl" = elle katılım (karar 15c)
      ..dirty = true
      ..dirtyWeek = st.weekKey;
    playerName = changedName;
    changedName = null;
    _changedHash = null;
    boards.clear();
    _resetFriends();
    _persist();
    notifyListeners();
    unawaited(flush());
  }

  /// "Farklı bir Play Games hesabı" → "Şimdi değil": seçim sıfırlanır, kuyruk o hesaba gönderilmez (karar 13).
  void declineChangedAccount() {
    st
      ..joined = false
      ..optedOut = true // karar 15c: "Şimdi değil" de ayrılmak sayılır
      ..autoPending = false
      ..acct = null
      ..dirty = false
      ..dirtyWeek = null;
    changedName = null;
    _changedHash = null;
    boards.clear();
    _resetFriends();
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
      friendBoards.clear();
      unawaited(flush());
    }
    return pts;
  }

  /// Bekleyen puanları gönderir (katılmış + oturum açık + hesap doğru ise). İnternet yoksa sonra yeniden denenir.
  Future<void> flush() async {
    // hesap bu oturumda doğrulanmadan (playerName) hiçbir şey gönderilmez: yedekten dönüşte başka hesaba gitmesin (karar 13)
    if (_flushing || !st.joined || !ready || changedName != null || playerName == null) return;
    final List<LbSubmission> plan = lbPlan(st, best, _clock());
    if (plan.isEmpty) return;
    _flushing = true;
    final int gen = _awardGen;
    bool ok = true;
    try {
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
      _persist();
      notifyListeners();
    } finally {
      _flushing = false;
    }
    if (ok && gen != _awardGen) await flush();
  }

  /// Tablo verisini yükler (ilk 20 + kendi sıran). Katılmamış / oturum yoksa bir şey yapmaz.
  Future<void> loadBoard(LbKind k) async {
    if (!st.joined || !ready || changedName != null) return;
    final String board = _boardOf(k);
    final LbSpan span = _spanOf(k);
    final List<LbRow>? rows = await api.top(board, span, 20);
    if (rows == null) {
      offline = true;
      notifyListeners();
      return;
    }
    final LbMine? mine = await api.mine(board, span);
    offline = false;
    boards[k] = LbBoard(rows, mine);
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
