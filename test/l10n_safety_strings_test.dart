// Kullanıcıya görünen metinler kullanıcının dilinde olmalı: bir dönem es, pt,
// ar ve zh dosyalarında alerjen uyarıları dahil yüzlerce metin İngilizce
// kalmıştı. İngilizceyle aynı kalan her metin burada bilerek listelenir.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String l) =>
    jsonDecode(File('lib/l10n/app_$l.arb').readAsStringSync())
        as Map<String, dynamic>;

/// Marka adları: hiçbir dilde çevrilmez.
const _brands = {'appTitle', 'premiumTitle', 'nutriScoreLabel'};

/// Yazımı İngilizceyle gerçekten aynı olan kelimeler, birimler ve biçimler.
const _sameInSpanishAndPortuguese = {
  'naturalLabel',
  'halal',
  'portionNormal',
  'macroLevelNormal',
  'catChocolate',
  'ramadanImsakIftar',
  'nutritionBasisGrams',
  'dailyCalorieSummary',
  'weightValue',
  'weightGoalProgress',
  'personalFitReasonGrams',
  'feedKcal',
  'healthDurationHm',
  'healthDurationM',
  'healthDistanceKm',
  'healthMs',
  'workoutYoga',
};

const _sameAsEnglish = {
  'es': {
    ..._brands,
    ..._sameInSpanishAndPortuguese,
    'filterGluten',
    'shoppingDefaultList',
  },
  'pt': {
    ..._brands,
    ..._sameInSpanishAndPortuguese,
    'filterLactose',
    'scanner',
    'healthBpm',
  },
  'ar': {..._brands, 'emailHint', 'healthChipHrv'},
  'zh': {
    ..._brands,
    'emailHint',
    'portion100g',
    'nutritionBasisGrams',
    'healthChipHrv',
  },
};

void main() {
  final en = _arb('en');

  for (final MapEntry(key: locale, value: allowed) in _sameAsEnglish.entries) {
    test('$locale: izinli olanlar dışında İngilizce metin kalmamış', () {
      final arb = _arb(locale);
      final sameOrMissing = {
        for (final k in en.keys)
          if (!k.startsWith('@') && (arb[k] == null || arb[k] == en[k])) k,
      };
      // Tam eşitlik: sonradan çevrilen anahtar izin listesinde unutulmasın.
      expect(sameOrMissing, allowed);
    });
  }
}
