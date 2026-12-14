/// Kullanıcının kişisel besin eşikleri (100 g başına).
///
/// Null alanlar varsayılan FSA / AB eşiklerine düşer.
class PersonalThresholds {
  final double? maxSugarPer100g;
  final double? maxSaltPer100g;
  final double? maxSatFatPer100g;
  final double? minFiberPer100g;
  final double? minProteinPer100g;

  const PersonalThresholds({
    this.maxSugarPer100g,
    this.maxSaltPer100g,
    this.maxSatFatPer100g,
    this.minFiberPer100g,
    this.minProteinPer100g,
  });

  bool get isEmpty =>
      maxSugarPer100g == null &&
      maxSaltPer100g == null &&
      maxSatFatPer100g == null &&
      minFiberPer100g == null &&
      minProteinPer100g == null;

  PersonalThresholds copyWith({
    double? maxSugarPer100g,
    bool clearMaxSugar = false,
    double? maxSaltPer100g,
    bool clearMaxSalt = false,
    double? maxSatFatPer100g,
    bool clearMaxSatFat = false,
    double? minFiberPer100g,
    bool clearMinFiber = false,
    double? minProteinPer100g,
    bool clearMinProtein = false,
  }) {
    return PersonalThresholds(
      maxSugarPer100g: clearMaxSugar
          ? null
          : (maxSugarPer100g ?? this.maxSugarPer100g),
      maxSaltPer100g: clearMaxSalt
          ? null
          : (maxSaltPer100g ?? this.maxSaltPer100g),
      maxSatFatPer100g: clearMaxSatFat
          ? null
          : (maxSatFatPer100g ?? this.maxSatFatPer100g),
      minFiberPer100g: clearMinFiber
          ? null
          : (minFiberPer100g ?? this.minFiberPer100g),
      minProteinPer100g: clearMinProtein
          ? null
          : (minProteinPer100g ?? this.minProteinPer100g),
    );
  }

  Map<String, dynamic> toJson() => {
    if (maxSugarPer100g != null) 'max_sugar': maxSugarPer100g,
    if (maxSaltPer100g != null) 'max_salt': maxSaltPer100g,
    if (maxSatFatPer100g != null) 'max_sat_fat': maxSatFatPer100g,
    if (minFiberPer100g != null) 'min_fiber': minFiberPer100g,
    if (minProteinPer100g != null) 'min_protein': minProteinPer100g,
  };

  factory PersonalThresholds.fromJson(Map<String, dynamic> json) {
    double? readNum(String key) {
      final v = json[key];
      return v is num ? v.toDouble() : null;
    }

    return PersonalThresholds(
      maxSugarPer100g: readNum('max_sugar'),
      maxSaltPer100g: readNum('max_salt'),
      maxSatFatPer100g: readNum('max_sat_fat'),
      minFiberPer100g: readNum('min_fiber'),
      minProteinPer100g: readNum('min_protein'),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PersonalThresholds &&
          maxSugarPer100g == other.maxSugarPer100g &&
          maxSaltPer100g == other.maxSaltPer100g &&
          maxSatFatPer100g == other.maxSatFatPer100g &&
          minFiberPer100g == other.minFiberPer100g &&
          minProteinPer100g == other.minProteinPer100g;

  @override
  int get hashCode => Object.hash(
    maxSugarPer100g,
    maxSaltPer100g,
    maxSatFatPer100g,
    minFiberPer100g,
    minProteinPer100g,
  );
}
