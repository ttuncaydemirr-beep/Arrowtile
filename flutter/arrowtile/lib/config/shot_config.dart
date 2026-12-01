// Arrowtile — shot_config.dart: mağaza ekran görüntüsü ayarı (1.3.0). YALNIZCA debug derlemesi.
//
// `flutter build apk --debug --dart-define=SHOT_PRESOLVE=30`: seviye (günlük bulmaca dahil) açılınca çıkabilen okların yaklaşık
// %30'u animasyonla kendiliğinden alınır → mağaza görüntüsünde "yarım çözülmüş" tahta (web betiğindeki REMOVE_FRAC ile aynı fikir).
//
// [kShotPresolve] bir DERLEME ZAMANI SABİTİDİR: yayın (release) derlemesinde `kReleaseMode == true` olduğundan değeri sabit `false`
// olur ve derleyici bu ayara bağlı kodu (game_screen.dart `_shotPresolve`) ikili dosyadan tamamen atar. Denetim:
//   - test/shot_config_test.dart (sabitin biçimi ve varsayılanı)
//   - CI `flutter` işi: yayın APK'sındaki libapp.so içinde "SHOTMODE-PRESOLVE" işaret metni BULUNMAMALI.
import 'package:flutter/foundation.dart' show kReleaseMode;

/// Alınacak okların yüzdesi (0 = kapalı). Yalnızca `--dart-define=SHOT_PRESOLVE=<yüzde>` ile verilir.
const int kShotPresolvePct = int.fromEnvironment('SHOT_PRESOLVE');

/// Ekran görüntüsü ayarı açık mı. Yayın derlemesinde her zaman (derleme sırasında) false.
const bool kShotPresolve = !kReleaseMode && kShotPresolvePct > 0;
