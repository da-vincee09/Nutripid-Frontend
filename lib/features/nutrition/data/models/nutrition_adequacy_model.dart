import 'package:meal_recommendation_app/core/utils/ingredient_display.dart';

// One optional ingredient that would balance a dish (e.g. 1 egg).
class SuggestedAddonModel {
  final String ingredient;
  final double quantity;
  final String unit;

  const SuggestedAddonModel({
    required this.ingredient,
    required this.quantity,
    required this.unit,
  });

  factory SuggestedAddonModel.fromJson(Map<String, dynamic> json) {
    return SuggestedAddonModel(
      ingredient: json['ingredient'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: (json['unit'] as String?) ?? '',
    );
  }

  // "1 egg", "100 g pechay", "2 pcs egg"
  String get label {
    final rounded = double.parse(quantity.toStringAsFixed(2));
    final qty = rounded == rounded.roundToDouble()
        ? rounded.toInt().toString()
        : rounded.toString();
    final u = unit.trim().toLowerCase();
    final showUnit = u.isNotEmpty && !(u == 'pcs' && rounded == 1);
    final name = formatIngredientName(ingredient).toLowerCase();
    return showUnit ? '$qty $u $name' : '$qty $name';
  }
}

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

  // Optional ingredients that would balance the dish (can be empty).
  final List<SuggestedAddonModel> suggestedAddons;

  // Recommended portion: servings of the dish + cups of cooked rice that
  // put the plate inside the per-meal calorie band.
  final int? recommendedServings;
  final double? recommendedRiceCups;
  final double? portionPlateKcal;
  final double? portionPlateKcalMin;
  final double? portionPlateKcalMax;
  final String portionCaloricAdequacy;
  final bool? portionAdequate;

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
    this.suggestedAddons = const [],
    this.recommendedServings,
    this.recommendedRiceCups,
    this.portionPlateKcal,
    this.portionPlateKcalMin,
    this.portionPlateKcalMax,
    this.portionCaloricAdequacy = 'unavailable',
    this.portionAdequate,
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
      suggestedAddons: ((json['suggested_addons'] as List<dynamic>?) ?? const [])
        .map((e) => SuggestedAddonModel.fromJson(e as Map<String, dynamic>))
        .toList(),
      recommendedServings: json['recommended_servings'] as int?,
      recommendedRiceCups: (json['recommended_rice_cups'] as num?)?.toDouble(),
      portionPlateKcal: (json['portion_plate_kcal'] as num?)?.toDouble(),
      portionPlateKcalMin: (json['portion_plate_kcal_min'] as num?)?.toDouble(),
      portionPlateKcalMax: (json['portion_plate_kcal_max'] as num?)?.toDouble(),
      portionCaloricAdequacy:
          (json['portion_caloric_adequacy'] as String?) ?? 'unavailable',
      portionAdequate: json['portion_adequate'] as bool?,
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

  // "Add 1 egg to balance this meal." or null when nothing is suggested.
  String? get addonHint {
    if (suggestedAddons.isEmpty) return null;
    final labels = suggestedAddons.map((a) => a.label).toList();
    final list = labels.length == 1
        ? labels.first
        : '${labels.sublist(0, labels.length - 1).join(', ')} and ${labels.last}';
    return 'Add $list to balance this meal.';
  }

  // Recommended-portion status.
  bool get hasPortion =>
      recommendedServings != null &&
      recommendedRiceCups != null &&
      portionPlateKcal != null;
  bool get portionWithin => portionCaloricAdequacy == 'within';
  bool get portionBelow => portionCaloricAdequacy == 'below';
  bool get portionAbove => portionCaloricAdequacy == 'above';

  // True only when the recommended portion is explicitly adequate.
  bool get isPortionBalanced => portionAdequate == true;

  // Rice energy in the recommended portion (about 200 kcal per cup).
  double? get portionRiceKcal =>
      recommendedRiceCups == null ? null : recommendedRiceCups! * 200;

  // Dish energy in the recommended portion (all servings of the dish).
  double? get portionDishKcal =>
      (portionPlateKcal == null || portionRiceKcal == null)
          ? null
          : portionPlateKcal! - portionRiceKcal!;

  // "1 serving + 2½ cups rice"
  String? get portionLabel {
    if (!hasPortion) return null;
    final servings = recommendedServings!;
    final cups = recommendedRiceCups!;
    final whole = cups.floor();
    final hasHalf = (cups - whole) >= 0.5;
    final cupText = whole == 0 ? '½' : (hasHalf ? '$whole½' : '$whole');
    final cupUnit = cups <= 1 ? 'cup' : 'cups';
    final servingUnit = servings == 1 ? 'serving' : 'servings';
    return '$servings $servingUnit + $cupText $cupUnit rice';
  }

  // Short summary for logs and debugging. Only the main verdict fields
  // are printed, not the whole model.
  @override
  String toString() =>
      'NutritionAdequacyModel(caloricAdequacy: $caloricAdequacy, '
      'plateCaloricAdequacy: $plateCaloricAdequacy, '
      'nutritionallyAdequate: $nutritionallyAdequate, plateAdequate: $plateAdequate)';

  // Value equality: two models with the same data count as equal, even if
  // they are different objects. Riverpod relies on this to decide whether
  // listeners need to rebuild after a reload.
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

  // Must use the same fields as == above. Equal objects have to produce the
  // same hash code, or Sets and Maps can behave incorrectly.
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