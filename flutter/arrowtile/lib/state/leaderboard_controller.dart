// Arrowtile — leaderboard_controller.dart: Faz B (1.4.0) sıralama durumu ve Play Games ile eşitleme (docs/31 kararlar 1–14).
// Kurallar core/leaderboard.dart'ta (saf Dart); burası kalıcılık (SaveStore, ayrı anahtar) + PlayGamesApi çağrılarını bağlar.
//
// Gizlilik akışı (karar 10, 13):
//  - Katılmamış oyuncu: yalnızca "Play Games hazır mı?" (evet/hayır) sorulur; ad/kimlik okunmaz, puan gönderilmez.
//  - "Sıralamaya katıl": gerekirse giriş penceresi → oyuncu okunur → kimliğin tuzlu özeti saklanır → puanlar gönderilir.
//  - Daha önce katılmış oyuncu: açılışta kimlik yalnızca özet karşılaştırması için okunur. Farklı hesap → gönderim durur,
//    oyuncuya sorulur ("Farklı bir Play Games hesabı").
//  - 1.4.1 açık katılım (docs/43 karar 17): kimse kendiliğinden eklenmez; sessiz Google oturumu katılım sayılmaz. En az bir
//    seviye bittikten sonra ana menüde bir kez soru ("Katıl" / "Hayır, teşekkürler"). Seçimden önce oyuncu adı/kimliği
//    okunmaz, puan gönderilmez, arkadaş tablosuna dokunulmaz.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/ads_config.dart' show AppInfo;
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

  /// gönderim başarılı ama Play sıra vermiyor: bir nedeni profilin herkese açık olmaması olabilir → "Nasıl açılır?"
  hidden,

  /// 1.4.5: Play Games hesabı bu oturumda doğrulanamadı (kimlik okunamadı): puan gönderilmez, kendi satırın bulunamaz → "Yeniden dene"
  unverified,

  /// 1.4.5: Play Games'te farklı bir hesap açık, oyuncuya sorulması bekleniyor → düğme soruyu açar
  changed,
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
  LeaderboardController({required this.store, required this.api, required this.stars, DateTime Function()? clock, this.bootInfo})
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

  /// 1.5.2: saat konumu ([LbBoot]); okunamazsa null → haftalık puan eskisi gibi yalnız etikete göre.
  final Future<LbBoot?> Function()? bootInfo;

  /// Telefonun saati değiştirilip düzeltildiyse o haftanın puanını geri verir ve Play'e yeniden gönderir.
  Future<void> _syncBoot() async {
    final LbBoot? b = await bootInfo?.call();
    if (b == null) return;
    final bool back = st.onBoot(b, _clock());
    if (back) _awardGen++; // süren gönderim eski puanla bitmiş sayılmasın
    _persist();
    if (!back) return;
    notifyListeners();
    await flush();
  }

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

  /// 1.4.1 (karar 17b): ana menü tek seferlik katılım sorusu gösterilmeli mi. Yalnız: en az bir seviye bitmiş, soru daha önce
  /// gösterilmemiş, katılmamış, ret/ayrılma kaydı yok, bekleyen hesap sorusu yok, katılım sürmüyor. 1.4.0'da katılmış oyuncu
  /// (joined=true) sorulmaz.
  bool get shouldAsk =>
      !st.asked && !st.joined && !st.optedOut && changedName == null && !busy && lbBestLevel(stars()) > 0;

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
      friendBoards[k] = lbResolveBoard(r.rows, mine, playerName, playerId: _playerId);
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


  /// 1.4.5: katılım / hesap her değiştiğinde (katıl, ayrıl, hesap kabulü / reddi, hesap doğrulanamadı) artar. Süren gönderim eski
  /// oturumdan kaldıysa durur ve yeni hesabın "gönderilmedi" işaretine dokunmaz.
  int _session = 0;
  int _flushSession = 0;

  /// Hesap şu an doğrulanıyor (kart bu sırada "doğrulanamadı" demez, puan gönderilmez).
  bool get verifying => _verifyRun != null;
  Future<void>? _verifyRun; // süren doğrulama: üst üste gelen refresh() çağrıları aynı yanıtı bekler

  void _newSession() {
    _session++;
    _verifyRun = null;
    _boardGen++; // önceki hesap için süren tablo yüklemesinin sonucu atılır
    _loading.clear();
  }

  Future<void> _verify() {
    final Future<void>? running = _verifyRun;
    if (running != null) return running;
    late final Future<void> run;
    run = _verifyAccount().whenComplete(() {
      if (identical(_verifyRun, run)) _verifyRun = null;
    });
    _verifyRun = run;
    return run;
  }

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
    unawaited(_syncBoot());
    ready = await api.isAuthenticated();
    // katılmış oyuncuda her dönüşte hesap yeniden doğrulanır: arka planda Play Games hesabı değiştiyse kuyruk yeni hesaba gitmesin (karar 13)
    if (st.joined && ready && changedName == null) {
      final bool known = _playerId != null;
      final Future<void> run = _verify();
      notifyListeners(); // "Yeniden Dene" basılınca kart hemen "Yükleniyor…" göstersin
      await run;
      // 1.4.5: hesap yeni doğrulandıysa, kimlik bilinmeden yüklenen tablolar atılır (kendi satırın işaretlenmemiş olabilir)
      if (!known && _playerId != null) {
        _boardGen++;
        boards.clear();
        _loading.clear();
      }
    }
    notifyListeners();
    await flush();
    final LbKind? k = viewKind;
    if (k != null && boards[k] == null) unawaited(loadBoard(k));
  }

  /// Katılım sorusu ekranda göründü (karar 17b): bir daha sorulmaz. Kapatmak / uygulamanın kapanması onay sayılmaz.
  void markAsked() {
    if (st.asked) return;
    st.asked = true;
    _persist();
    notifyListeners();
  }

  /// Sorudaki "Hayır, teşekkürler" (karar 17b): ret kaydı; bir daha sorulmaz. Hiçbir şey okunmaz/gönderilmez.
  void declineAsk() {
    if (st.joined) return;
    st.asked = true;
    _markOut();
    _persist();
    notifyListeners();
  }

  void _markOut() {
    st
      ..optedOut = true
      ..outAt = lbDay(_clock())
      ..outVer = AppInfo.version;
  }

  void _markJoined() {
    st
      ..joined = true
      ..optedOut = false
      ..outAt = null // eski ret kaydı katılımla geçersiz (karar 17c: tercih kaydı tek)
      ..outVer = null
      ..joinedAt = lbDay(_clock())
      ..joinedVer = AppInfo.version;
  }

  Future<void> _verifyAccount() async {
    final int session = _session;
    final PgPlayer? p = await api.player();
    if (session != _session) return; // 1.4.5: okuma sürerken ayrıldı / hesap değişti: bu yanıt eski
    if (p == null) {
      // hesap okunamadı (hata / zaman aşımı): doğrulanmamış sayılır, gönderim durur (karar 13: doğrulanmadan gönderme)
      _session++;
      playerName = null;
      _playerId = null;
      return;
    }
    final String h = lbAccountHash(st.salt, p.id);
    if (h == st.acct) {
      playerName = p.name;
      _playerId = p.id;
    } else {
      _session++;
      playerName = null;
      _playerId = null;
      changedName = p.name;
      _changedHash = h;
      _resetFriends();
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
        // daha önce başka hesapla katılmış (yedekten dönüş; 1.4.5: "Sıralamadan ayrıl" sonrası da): sessizce geçilmez, sorulur (karar 13)
        changedName = p.name;
        _changedHash = h;
        _changedId = p.id;
        return false;
      }
      _newSession();
      st
        ..acct = h
        ..dirty = true
        ..dirtyWeek = st.weekKey;
      _markJoined(); // elle katılım / sorudaki "Katıl" (karar 17b): yerel puanlar katılımda gönderilir
      playerName = p.name;
      _playerId = p.id;
      changedName = null;
      _changedHash = null;
      _changedId = null;
      boards.clear();
      _resetFriends();
      _persist();
      unawaited(flush()); // başarılı gönderim sonrası açık sekme yeniden yüklenir (_reloadAfterSend)
      return true;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// "Sıralamadan ayrıl" (karar 12): gönderim durur; daha önce gönderilenler Play Games'te kalır. Yerel puanlar korunur.
  /// 1.4.5: hesap özeti (acct) kalır; sonra başka bir hesapla katılınırsa puanlar sessizce ona gitmesin, join() sorsun.
  void leave() {
    _newSession();
    st
      ..joined = false
      ..dirty = false // bekleyen gönderim kesilir (karar 17c)
      ..dirtyWeek = null;
    _markOut();
    playerName = null;
    _playerId = null;
    changedName = null;
    _changedHash = null;
    _changedId = null;
    sendFailed = false;
    boards.clear();
    _resetFriends();
    _persist();
    notifyListeners();
  }

  /// "Farklı bir Play Games hesabı" → "Evet, katıl": yeni hesapla devam, puanlar ona gönderilir.
  void acceptChangedAccount() {
    final String? h = _changedHash;
    if (h == null) return;
    _newSession();
    st
      ..acct = h
      ..dirty = true
      ..dirtyWeek = st.weekKey;
    _markJoined(); // "Evet, katıl" = elle katılım
    playerName = changedName;
    _playerId = _changedId;
    changedName = null;
    _changedHash = null;
    _changedId = null;
    boards.clear();
    _resetFriends();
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
    if (changedName != null) return LbMissing.changed;
    final LbBoard? b = boards[k];
    if (b == null || localValue(k) <= 0) return LbMissing.none;
    if (_playerId == null) return verifying ? LbMissing.none : LbMissing.unverified;
    if (sendFailed) return LbMissing.notSent;
    if (b.mine?.ranked ?? false) return LbMissing.none;
    if (lbPlan(st, best, _clock()).isNotEmpty) return LbMissing.notSent;
    return b.mineFailed ? LbMissing.none : LbMissing.hidden;
  }

  /// "Farklı bir Play Games hesabı" → "Şimdi değil": katılım sıfırlanır, kuyruk o hesaba gönderilmez (karar 13).
  /// 1.4.5: önceki hesabın özeti kalır; aynı farklı hesapla yeniden "Katıl"a basılırsa yine sorulur.
  void declineChangedAccount() {
    _newSession();
    st
      ..joined = false
      ..dirty = false
      ..dirtyWeek = null;
    _markOut(); // "Şimdi değil" de ayrılmak sayılır
    changedName = null;
    _changedHash = null;
    _changedId = null;
    sendFailed = false;
    boards.clear();
    _resetFriends();
    _persist();
    notifyListeners();
  }

  /// Seviye sonu (yalnızca normal seviyeler; günlük bulmaca çağırmaz — karar 7). Kazanılan puanı döndürür.
  int award(int id, int prevStars, int stars, bool relaxed) {
    final int pts = lbLevelDelta(id, prevStars, stars, relaxed);
    // 1.4.5: eski yedek içe aktarılıp aynı yıldızlar yeniden kazanılırsa haftalık puana ikinci kez eklenmez
    final int seen = st.credited[id] ?? 0;
    final int week = seen > prevStars ? lbLevelDelta(id, seen, stars, relaxed) : pts;
    st.award(pts, _clock(), week: week);
    if (st.weekBoot == null) unawaited(_syncBoot()); // hafta uygulama açıkken döndü: yeni haftanın saat konumu hemen ölçülsün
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
  /// Gönderim sürüyorsa aynı gönderimin bitmesi beklenir; süren gönderim önceki hesaptan kaldıysa (1.4.5) onun ardından yenisi yapılır.
  Future<void> flush() {
    final Future<void>? running = _flushRun;
    if (running != null && _flushSession == _session) return running;
    _flushSession = _session;
    final Future<bool> run = running == null ? _flush() : running.then((_) => _flush(), onError: (Object _) => _flush());
    late final Future<void> done;
    done = run.then(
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
    if (!st.joined || !ready || changedName != null || playerName == null || verifying) return false;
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
    final int session = _session;
    bool ok = true;
    for (final LbSubmission s in plan) {
      if (session != _session) return false; // 1.4.5: ayrıldı / hesap değişti → kalanlar gönderilmez
      if (!await api.submit(s.board, s.value)) {
        ok = false;
        break;
      }
    }
    if (session != _session) return false; // 1.4.5: "gönderildi" yalnız gönderimi başlatan hesap için geçerli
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
    final String board = _boardOf(k);
    final LbSpan span = _spanOf(k);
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

  /// Yedek kodu içe aktarıldıktan sonra (AppController.importBackup). [before]: içe aktarmadan önceki yıldızlar.
  /// [points]: koddaki toplam puan (1.5.2; eski kodda null).
  void onBackupImported({Map<int, int> before = const <int, int>{}, int? points}) {
    st.onBackupImported(stars(), before: before, points: points);
    _awardGen++; // gönderim sürerken içe aktarılırsa yeni toplam da gönderilsin
    _persist();
    notifyListeners();
    unawaited(flush());
  }
}
