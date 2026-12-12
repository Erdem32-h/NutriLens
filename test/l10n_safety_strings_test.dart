// Alerjen ve sağlık uyarıları kullanıcının dilinde olmalı: bir dönem es, pt,
// ar ve zh dosyalarında İngilizce kalmışlardı.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String l) =>
    jsonDecode(File('lib/l10n/app_$l.arb').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  // Yazımı İngilizceyle meşru olarak aynı olabilen adlar.
  const sameSpellingOk = {'filterGluten', 'filterMsg', 'filterLactose'};
  const warnings = {
    'allergenWarningTitle',
    'containsPalmOil',
    'mayContainTransFat',
    'containsFlavoring',
    'highSugar',
    'moderateSugar',
    'highSaturatedFat',
    'highSalt',
    'lowLevel',
    'highLevel',
    'criticalLevel',
    'veryHighLevel',
    'risky',
    'caution',
    'safeLabel',
    'bannedAdditive',
    'counterfeitWarningTitle',
  };

  for (final locale in ['es', 'pt', 'ar', 'zh']) {
    test('$locale: alerjen ve uyarı metinleri çevrilmiş', () {
      final en = _arb('en');
      final arb = _arb(locale);
      final keys = en.keys.where(
        (k) =>
            (k.startsWith('filter') && !sameSpellingOk.contains(k)) ||
            warnings.contains(k),
      );
      final untranslated = [
        for (final k in keys)
          if (en[k] is String && arb[k] == en[k]) k,
      ];
      expect(untranslated, isEmpty);
    });
  }
}
