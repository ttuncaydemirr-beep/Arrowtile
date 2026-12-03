// 1.3.0 günlük bulmaca başlığındaki tarih biçimi (sahip onayı 3 Aralık 2026):
//  - "gün + ay" artık takvim başlığının yalın ay adlarıyla (calMonths) değil, tarih için ayrı listeyle (calMonthsDate) ve
//    dile özgü kalıpla (calDayMonth) yazılır: ru "2 декабря", es "2 de diciembre", pt "2 de dezembro", de "2. Dezember";
//    tr, en, ar, id eskisi gibi.
//  - takvim başlığındaki "Ay Yıl" (calMonths) değişmez.
import 'package:arrowtile/core/save_data.dart' show kLangs;
import 'package:arrowtile/l10n/app_localizations.dart';
import 'package:arrowtile/ui/screens/daily_dialogs.dart' show dayLabel;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const Map<String, List<String>> _monthsDate = <String, List<String>>{
  'tr': <String>['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'],
  'en': <String>['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  'de': <String>['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'],
  'ar': <String>['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  'es': <String>['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'],
  'pt': <String>['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'],
  'ru': <String>['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'],
  'id': <String>['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'],
};

String _expected(String lang, int day, int month) {
  final String m = _monthsDate[lang]![month - 1];
  switch (lang) {
    case 'de':
      return '$day. $m';
    case 'es':
    case 'pt':
      return '$day de $m';
    default:
      return '$day $m';
  }
}

String _two(int v) => v < 10 ? '0$v' : '$v';

void main() {
  test('8 dil kapsandı', () => expect(_monthsDate.keys.toSet(), kLangs.toSet()));

  for (final String lang in kLangs) {
    test('$lang: 12 ayın her biri için "gün + ay" doğru (1., 2. ve ayın son günü)', () {
      final AppLocalizations loc = lookupAppLocalizations(Locale(lang));
      for (int month = 1; month <= 12; month++) {
        final int last = DateTime.utc(2026, month + 1, 0).day;
        for (final int day in <int>[1, 2, last]) {
          expect(dayLabel(loc, '2026-${_two(month)}-${_two(day)}'), _expected(lang, day, month), reason: '$lang 2026-$month-$day');
        }
      }
    });
  }

  test('sahibin örnekleri birebir: ru, es, pt, de; tr, en, ar, id eskisi gibi', () {
    String l(String lang) => dayLabel(lookupAppLocalizations(Locale(lang)), '2026-12-02');
    expect(l('ru'), '2 декабря');
    expect(l('es'), '2 de diciembre');
    expect(l('pt'), '2 de dezembro');
    expect(l('de'), '2. Dezember');
    expect(l('tr'), '2 Aralık');
    expect(l('en'), '2 December');
    expect(l('ar'), '2 ديسمبر');
    expect(l('id'), '2 Desember');
  });

  test('takvim başlığının ay adları (calMonths) değişmedi', () {
    const Map<String, String> dec = <String, String>{
      'tr': 'Aralık', 'en': 'December', 'de': 'Dezember', 'ar': 'ديسمبر',
      'es': 'Diciembre', 'pt': 'Dezembro', 'ru': 'Декабрь', 'id': 'Desember',
    };
    for (final String lang in kLangs) {
      final List<String> m = lookupAppLocalizations(Locale(lang)).calMonths.split(',');
      expect(m.length, 12, reason: lang);
      expect(m[11], dec[lang], reason: lang);
    }
  });

  test('tarih ay listesi her dilde 12 öğe', () {
    for (final String lang in kLangs) {
      expect(lookupAppLocalizations(Locale(lang)).calMonthsDate.split(',').length, 12, reason: lang);
    }
  });
}
