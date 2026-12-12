import '../../../core/constants/score_constants.dart';

/// Deterministic, AI-free dictionary mapping free-text shopping terms
/// (Turkish & English) to NutriLens's 21 canonical product categories.
///
/// Uses whole-word / phrase matching so short tokens like "su" do not falsely
/// match "sucuk" or "mısır unu".
abstract final class ShoppingCategoryMatcher {
  /// Ordered from most specific phrases to broader single words.
  static const List<(List<String>, String)> _rules = [
    (
      ['meyve suyu', 'portakal suyu', 'elma suyu', 'vişne suyu', 'juice'],
      'meyve_suyu',
    ),
    (
      [
        'maden suyu',
        'soda',
        'kola',
        'gazoz',
        'enerji içeceği',
        'ice tea',
        'soğuk çay',
        'cola',
      ],
      'gazli_icecek',
    ),
    (
      [
        'zeytinyağı',
        'ayçiçek yağı',
        'tereyağı',
        'tereyağ',
        'margarin',
        'sıvı yağ',
        'olive oil',
        'butter',
      ],
      'yag',
    ),
    (
      [
        'fıstık ezmesi',
        'fındık ezmesi',
        'nutella',
        'çikolata',
        'gofret',
        'chocolate',
      ],
      'cikolata',
    ),
    (
      [
        'beyaz peynir',
        'kaşar',
        'kaşar peyniri',
        'labne',
        'lor',
        'tulum',
        'peynir',
        'cheese',
      ],
      'peynir',
    ),
    (['yoğurt', 'süzme yoğurt', 'ayran', 'kefir', 'yogurt'], 'yogurt'),
    (
      [
        'süt',
        'yarım yağlı süt',
        'tam yağlı süt',
        'laktozsuz süt',
        'badem sütü',
        'yulaf sütü',
        'milk',
      ],
      'sut',
    ),
    (
      [
        'ekmek',
        'tost ekmeği',
        'tam buğday ekmek',
        'ekşi maya',
        'lavaş',
        'simit',
        'bread',
      ],
      'ekmek',
    ),
    (
      [
        'makarna',
        'spagetti',
        'erişte',
        'bulgur',
        'mercimek',
        'nohut',
        'fasulye',
        'pirinç',
        'pasta',
        'lentils',
      ],
      'makarna',
    ),
    (
      [
        'yulaf',
        'müsli',
        'granola',
        'mısır gevreği',
        'gevrek',
        'cereal',
        'oats',
      ],
      'gevrek',
    ),
    (
      ['bisküvi', 'kraker', 'kek', 'kurabiye', 'biscuit', 'cookie', 'cracker'],
      'biskuvi',
    ),
    (['cips', 'patates cipsi', 'mısır cipsi', 'chips'], 'cips'),
    (
      [
        'kuruyemiş',
        'fındık',
        'badem',
        'ceviz',
        'fıstık',
        'kaju',
        'çekirdek',
        'nuts',
      ],
      'kuruyemis',
    ),
    (['reçel', 'bal', 'pekmez', 'tahin', 'helva', 'jam', 'honey'], 'recel_bal'),
    (
      [
        'sucuk',
        'salam',
        'sosis',
        'pastırma',
        'kavurma',
        'jambon',
        'ton balığı',
        'tavuk',
        'et',
      ],
      'et_sarkuteri',
    ),
    (['dondurma', 'ice cream'], 'dondurma'),
    (
      [
        'ketçap',
        'mayonez',
        'hardal',
        'salça',
        'sos',
        'sirke',
        'ketchup',
        'mayo',
        'sauce',
      ],
      'sos',
    ),
    (
      [
        'kahve',
        'türk kahvesi',
        'filtre kahve',
        'çay',
        'yeşil çay',
        'bitki çayı',
        'coffee',
        'tea',
      ],
      'kahve_cay',
    ),
    (['şekerleme', 'sakız', 'jelibon', 'lokum', 'candy'], 'sekerleme'),
    (
      ['hazır çorba', 'noodle', 'pizza', 'mantı', 'hazır yemek', 'çorba'],
      'hazir_yemek',
    ),
    (['su', 'içme suyu', 'water'], 'su'),
  ];

  /// Returns a canonical category key (e.g. `'sut'`) or `null` if unknown.
  static String? match(String rawInput) {
    final normalized = ScoreConstants.normalizeTurkish(rawInput).trim();
    if (normalized.isEmpty) return null;

    // Pad with spaces so word-boundary check is fast and handles Turkish chars.
    final padded =
        ' ${normalized.replaceAll(RegExp(r'[^a-z0-9çğıöşü]+'), ' ').trim()} ';
    if (padded.trim().isEmpty) return null;

    for (final (keywords, category) in _rules) {
      for (final kw in keywords) {
        final normKw = ScoreConstants.normalizeTurkish(kw);
        if (padded.contains(' $normKw ')) {
          return category;
        }
      }
    }
    return null;
  }
}
