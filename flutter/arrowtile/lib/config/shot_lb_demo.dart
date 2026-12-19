// Arrowtile — shot_lb_demo.dart: mağaza ekran görüntüsü için ÖRNEK sıralama verisi (7. kare). YALNIZCA debug derlemesi.
//
// `flutter build apk --debug --dart-define=SHOT_LB_DEMO=true`: Play Games yerine bu sahte kaynak kullanılır; Sıralama ekranı
// uydurma oyuncularla dolu görünür. Ağ yok, puan gönderilmez, gerçek Play Games hesabına dokunulmaz.
// Adlar tamamen uydurma takma adlardır (gerçek kişi adı değil). Değerler sabit, makul büyüklükte.
//
// [kShotLbDemo] bir DERLEME ZAMANI SABİTİDİR: yayın (release) derlemesinde `kReleaseMode == true` olduğundan değeri sabit `false`
// olur; main.dart'taki tek kullanım yerinde dal atılır ve bu sınıf ikili dosyaya girmez. Denetim:
//   - test/shot_lb_demo_test.dart (sabitin varsayılanı, veri biçimi)
//   - CI `flutter` işi: yayın APK'sındaki libapp.so içinde "SHOTMODE-LBDEMO" işaret metni BULUNMAMALI.
import 'package:flutter/foundation.dart' show debugPrint, kReleaseMode;

import '../core/leaderboard.dart' show kLbBest, kLbTotal, kLbWeekly;
import '../services/play_games_service.dart';

/// Örnek sıralama kaynağı açık mı. Yayın derlemesinde her zaman (derleme sırasında) false.
const bool kShotLbDemo = !kReleaseMode && bool.fromEnvironment('SHOT_LB_DEMO');

/// Görüntüdeki oyuncunun sırası (listede vurgulu satır + "Senin sıran" kartı).
const int kShotLbMyRank = 7;

/// Dile göre uydurma takma adlar: ilk 19'u diğer oyuncular, sonuncusu görüntüdeki oyuncu.
const Map<String, List<String>> kShotLbNames = <String, List<String>>{
  'tr': <String>['KırmızıTilki', 'GeceKuşu', 'MaviKarınca', 'SessizNehir', 'OkçuPapağan', 'ZeytinDalı', 'BulmacaKedisi', 'Fırtına77',
    'TurunçBaykuş', 'KaplumbağaHızlı', 'Mürekkep', 'YıldızAvcısı', 'PamukBulut', 'LaleBahçesi', 'ÇınarKökü', 'KumSaati', 'Lokum',
    'DemirKarga', 'SimitSever', 'OkKaşifi'],
  'en': <String>['RedFox', 'NightOwl', 'PuzzlePanda', 'SlideQueen', 'TileWizard', 'QuietRiver', 'NeonMoth', 'BoardBoss',
    'CopperKite', 'MapleLeaf', 'PixelPine', 'LuckyClover', 'ArrowAce', 'SleepyLynx', 'ZigZag', 'MintTea', 'StarHopper',
    'PaperCrane', 'OrbitCat', 'ArrowScout'],
  'de': <String>['Pfeilkönig', 'Knobelfee', 'Zickzack', 'Rätselhai', 'Nachteule', 'Labyrinth', 'Kieselstein', 'Sternschnuppe',
    'Brezelfan', 'Waldkauz', 'Blitzmaus', 'Nebelfuchs', 'Kompass', 'Hummelflug', 'Tüftler', 'Eiszapfen', 'Wolkenläufer',
    'Feuerkäfer', 'Pustekuchen', 'Pfeilfuchs'],
  'ar': <String>['نجمة_الليل', 'صقر_الصحراء', 'غزال_سريع', 'قمر_فضي', 'سهم_ذهبي', 'نسمة_بحر', 'لغز_الواحة', 'فارس_الرمال',
    'وردة_الصباح', 'برق', 'نخلة_عالية', 'بومة_حكيمة', 'موجة_زرقاء', 'شهاب', 'قطة_الألغاز', 'نجم_القطب', 'غيمة', 'فنار',
    'زيتونة', 'سهم_مسافر'],
  'es': <String>['ZorroRojo', 'BúhoNocturno', 'FlechaVeloz', 'GatoAcertijo', 'NubeAzul', 'Remolino', 'LunaPlateada', 'Tortuguita',
    'ReinaDelTablero', 'Cometa', 'Girasol', 'PingüinoSabio', 'Laberinto', 'Chispa', 'MarDeFondo', 'Pimentón', 'Brújula',
    'Colibrí', 'Mazapán', 'ZorroRápido'],
  'pt': <String>['LoboCinza', 'CorujaNoturna', 'SetaLigeira', 'GatoCharada', 'NuvemAzul', 'Redemoinho', 'LuaPrateada',
    'Tartaruguinha', 'ReiDoTabuleiro', 'Cometa', 'Girassol', 'PinguimSábio', 'Labirinto', 'Faísca', 'MarAberto', 'Pipoca',
    'Bússola', 'BeijaFlor', 'Paçoca', 'RaposaVeloz'],
  'ru': <String>['РыжийЛис', 'НочнаяСова', 'ЛовкийЁж', 'КотЗагадка', 'СинееОблако', 'Вихрь', 'СеребрянаяЛуна',
    'Черепашка', 'КорольДоски', 'Комета', 'Подсолнух', 'МудрыйПингвин', 'Лабиринт', 'Искорка', 'Ёжик42', 'Пряник',
    'Компас', 'Колибри', 'Ромашка', 'ЛисСтрелок'],
  'id': <String>['RubahMerah', 'BurungHantu', 'PanahKilat', 'KucingTekaTeki', 'AwanBiru', 'Pusaran', 'BulanPerak', 'KuraKura',
    'RajaPapan', 'Komet', 'BungaMatahari', 'PenguinBijak', 'Labirin', 'Percikan', 'OmbakPantai', 'Martabak', 'Kompas',
    'Kolibri', 'Klepon', 'KucingOranye'],
};

/// Tablo başına sabit değerler (20 satır, azalan). Sıra [kShotLbMyRank] görüntüdeki oyuncunun.
const Map<String, List<int>> kShotLbValues = <String, List<int>>{
  kLbWeekly: <int>[6150, 5700, 5350, 4900, 4600, 4250, 3900, 3650, 3400, 3150, 2950, 2700, 2500, 2350, 2150, 1950, 1800, 1650,
    1500, 1350],
  kLbTotal: <int>[248500, 219300, 196800, 174250, 158900, 141600, 126450, 113200, 101750, 92300, 84150, 76800, 69400, 63250,
    57100, 51900, 46750, 42300, 38150, 34600],
  kLbBest: <int>[1840, 1615, 1452, 1306, 1188, 1043, 927, 846, 765, 702, 641, 588, 530, 487, 446, 402, 365, 331, 300, 274],
};

/// Debug çekim derlemesinde Play Games yerine kullanılan sahte kaynak. [lang] oyunun o anki dilini verir.
class ShotLbDemoApi implements PlayGamesApi {
  ShotLbDemoApi() {
    debugPrint('SHOTMODE-LBDEMO: örnek sıralama verisi açık (yalnız mağaza görüntüsü)');
  }

  /// Oyunun o anki dili (main.dart denetleyici kurulunca bağlar).
  String Function() lang = () => 'en';

  List<String> get _names => kShotLbNames[lang()] ?? kShotLbNames['en']!;

  @override
  Future<bool> isAuthenticated() async => true;

  @override
  Future<bool> signIn() async => true;

  @override
  Future<PgPlayer?> player() async => PgPlayer('shot-demo', _names.last);

  @override
  Future<bool> submit(String board, int value) async => true;

  @override
  Future<List<LbRow>?> top(String board, LbSpan span, int max) async {
    final List<int> v = kShotLbValues[board] ?? kShotLbValues[kLbWeekly]!;
    final List<String> n = _names;
    final List<LbRow> rows = <LbRow>[];
    int other = 0;
    for (int r = 1; r <= v.length && r <= max; r++) {
      rows.add(LbRow(r, r == kShotLbMyRank ? n.last : n[other++], v[r - 1]));
    }
    return rows;
  }

  @override
  Future<LbMine?> mine(String board, LbSpan span) async {
    final List<int> v = kShotLbValues[board] ?? kShotLbValues[kLbWeekly]!;
    return LbMine(kShotLbMyRank, v[kShotLbMyRank - 1]);
  }

  // mağaza görüntüsü yalnız Herkes tablosunu gösterir; Arkadaşlar örnek verisi yok
  @override
  Future<LbFriendsResult> friendsTop(String board, LbSpan span, int max) async => const LbFriendsResult(LbFriendsStatus.failed);

  @override
  Future<LbMine?> friendsMine(String board, LbSpan span) async => null;
}
