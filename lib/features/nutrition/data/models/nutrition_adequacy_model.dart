// Represents the nutritional adequacy information of a meal.
class NutritionAdequacyModel {
  // Ulam-only calorie verdict: within, below, above or unavailable.
  final String caloricAdequacy;

  // Percentage distribution of Go, Grow, and Glow (dish only).
  final Map<String, double>? foodGroupProportions;

  // Whether the dish's Grow/Glow balance meets the Pinggang Pinoy bands.
  final bool? foodGroupAdequate;

  // Ulam-only overall verdict.
  final bool? nutritionallyAdequate;

  // Plate = dish + about 1.5 cups of cooked rice (300 kcal).
  final String plateCaloricAdequacy;
  final bool? plateAdequate;
  final double? plateKcal;
  final double? plateKcalMin;
  final double? plateKcalMax;

  // True for staple meals (e.g. garlic fried rice), which are not judged as an ulam.
  final bool isStaple;

  const NutritionAdequacyModel({
    required this.caloricAdequacy,
    this.foodGroupProportions,
    this.foodGroupAdequate,
    this.nutritionallyAdequate,
    this.plateCaloricAdequacy = 'unavailable',
    this.plateAdequate,
    this.plateKcal,
    this.plateKcalMin,
    this.plateKcalMax,
    this.isStaple = false,
  });

  factory NutritionAdequacyModel.fromJson(Map<String, dynamic> json) {
    return NutritionAdequacyModel(
      caloricAdequacy: json['caloric_adequacy'] as String,
      foodGroupProportions: (json['food_group_proportions'] as Map<String, dynamic>?)
          ?.map((key, value) => MapEntry(key, (value as num).toDouble())),
      foodGroupAdequate: json['food_group_adequate'] as bool?,
      nutritionallyAdequate: json['nutritionally_adequate'] as bool?,
      plateCaloricAdequacy:
          (json['plate_caloric_adequacy'] as String?) ?? 'unavailable',
      plateAdequate: json['plate_adequate'] as bool?,
      plateKcal: (json['plate_kcal'] as num?)?.toDouble(),
      plateKcalMin: (json['plate_kcal_min'] as num?)?.toDouble(),
      plateKcalMax: (json['plate_kcal_max'] as num?)?.toDouble(),
      isStaple: (json['is_staple'] as bool?) ?? false,
    );
  }

  // Ulam-only calorie status.
  bool get isWithin => caloricAdequacy == 'within';
  bool get isBelow => caloricAdequacy == 'below';
  bool get isAbove => caloricAdequacy == 'above';
  bool get isUnavailable => caloricAdequacy == 'unavailable';

  // Plate-level calorie status.
  bool get plateWithin => plateCaloricAdequacy == 'within';
  bool get plateBelow => plateCaloricAdequacy == 'below';
  bool get plateAbove => plateCaloricAdequacy == 'above';

  // True only when the ulam-only verdict is explicitly adequate.
  bool get isBalanced => nutritionallyAdequate == true;

  // True only when the plate (dish + rice) is explicitly adequate.
  bool get isPlateBalanced => plateAdequate == true;

  // Each food group's percentage of the dish, or zero if unavailable.
  double get goPercent => foodGroupProportions?['go'] ?? 0;
  double get growPercent => foodGroupProportions?['grow'] ?? 0;
  double get glowPercent => foodGroupProportions?['glow'] ?? 0;

  // Grow's share of the dish's Grow + Glow (what the verdict is based on).
  double get growShareOfUlam {
    final total = growPercent + glowPercent;
    return total == 0 ? 0 : (growPercent / total) * 100;
  }

  // Dish calories (plate minus the 300 kcal rice), when known.
  double? get dishKcal => plateKcal == null ? null : plateKcal! - 300;

  String get caloricAdequacyLabel {
    switch (caloricAdequacy) {
      case 'within':
        return 'Fits your daily calorie needs';
      case 'below':
        return 'Below your per-meal calorie target';
      case 'above':
        return 'Above your per-meal calorie target';
      default:
        return 'Set your activity level to see this';
    }
  }

  @override
  String toString() =>
      'NutritionAdequacyModel(caloricAdequacy: $caloricAdequacy, '
      'plateCaloricAdequacy: $plateCaloricAdequacy, '
      'nutritionallyAdequate: $nutritionallyAdequate, plateAdequate: $plateAdequate)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NutritionAdequacyModel &&
        other.caloricAdequacy == caloricAdequacy &&
        other.foodGroupAdequate == foodGroupAdequate &&
        other.nutritionallyAdequate == nutritionallyAdequate &&
        other.plateCaloricAdequacy == plateCaloricAdequacy &&
        other.plateAdequate == plateAdequate &&
        other.plateKcal == plateKcal &&
        other.plateKcalMin == plateKcalMin &&
        other.plateKcalMax == plateKcalMax &&
        other.isStaple == isStaple;
  }

  @override
  int get hashCode => Object.hash(
        caloricAdequacy,
        foodGroupAdequate,
        nutritionallyAdequate,
        plateCaloricAdequacy,
        plateAdequate,
        plateKcal,
        plateKcalMin,
        plateKcalMax,
        isStaple,
      );
}