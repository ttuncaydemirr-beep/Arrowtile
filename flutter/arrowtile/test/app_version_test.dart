// Uygulama içinde gösterilen sürüm (AppInfo.version) pubspec.yaml'daki sürümle aynı olmalı.
// 1.2.5 ve 1.3.0 yayınlarında Ayarlar/destek e-postası/tanılama "1.2.4" gösteriyordu (1.4.0 denetimi, docs/32).
// Sürüm her yükseltildiğinde bu test, AppInfo.version da güncellenmezse düşer.
import 'dart:io';

import 'package:arrowtile/config/ads_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppInfo.version pubspec.yaml sürümüyle aynı', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    final RegExpMatch? m = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$', multiLine: true).firstMatch(pubspec);
    expect(m, isNotNull, reason: 'pubspec.yaml içinde "version: x.y.z+n" satırı bulunamadı');
    expect(AppInfo.version, m!.group(1));
  });

  test('AppInfo.version biçimi x.y.z', () {
    expect(RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+$').hasMatch(AppInfo.version), isTrue);
  });
}
