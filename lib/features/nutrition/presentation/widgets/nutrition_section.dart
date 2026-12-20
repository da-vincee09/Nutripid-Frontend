import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/widgets/section_card.dart';
import 'package:meal_recommendation_app/features/meals/presentation/providers/meal_provider.dart';
import 'package:meal_recommendation_app/features/nutrition/data/models/nutrition_adequacy_model.dart';
import 'package:meal_recommendation_app/features/nutrition/presentation/widgets/food_group_plate.dart';
import 'package:meal_recommendation_app/features/nutrition/presentation/widgets/plate_calorie_gauge.dart';

// Loads the nutrition data for a meal and shows the matching card.
// Has its own provider, so a nutrition failure only affects this card and
// not the rest of the meal page.
class NutritionSection extends ConsumerWidget {
  final String mealId;
  final int currentServings;
  final ValueChanged<int> onUseServings;

  const NutritionSection({
    super.key,
    required this.mealId,
    required this.currentServings,
    required this.onUseServings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nutritionAsync = ref.watch(mealNutritionAdequacyProvider(mealId));

    return nutritionAsync.when(
      loading: () => const SectionCard(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.burntOrange,
              ),
            ),
          ),
        ),
      ),
      error: (error, _) => SectionCard(
        child: Text(
          'Unable to load nutrition info right now.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.lightSecondaryText,
              ),
        ),
      ),
      data: (nutrition) => _NutritionCard(
        nutrition: nutrition,
        currentServings: currentServings,
        onUseServings: onUseServings,
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  final NutritionAdequacyModel nutrition;
  final int currentServings;
  final ValueChanged<int> onUseServings;

  const _NutritionCard({
    required this.nutrition,
    required this.currentServings,
    required this.onUseServings,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Staples (e.g. garlic fried rice) are not judged as an ulam.
    if (nutrition.isStaple) {
      return SectionCard(
        child: Row(
          children: [
            const Icon(Icons.rice_bowl_outlined,
                color: AppColors.burntOrange, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'This is a staple (Go food). Pair it with an ulam such as a '
                'vegetable or protein dish.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ),
          ],
        ),
      );
    }

    // No activity level / profile data yet.
    if (nutrition.isUnavailable) {
      return SectionCard(
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                color: AppColors.burntOrange, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Set your activity level in your profile to see how this meal fits your calorie needs.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => context.push('/profile'),
              child: const Text('Set up'),
            ),
          ],
        ),
      );
    }

        // Maps the server's calorie verdict to the icon, colour, title and
        // optional tip shown at the top of the card. Anything unrecognised
        // falls into the last case.
        final (verdictIcon, verdictColor, verdictTitle, verdictTip) =
        switch (nutrition.portionCaloricAdequacy) {
      'within' => (
          Icons.check_circle_rounded,
          AppColors.olive,
          'Fits your calorie needs at the recommended portion',
          null,
        ),
      'below' => (
          Icons.arrow_downward_rounded,
          AppColors.burntOrange,
          'Still light for a full meal',
          'Even the largest portion falls short. Add a side dish or another ulam.',
        ),
      'above' => (
          Icons.arrow_upward_rounded,
          AppColors.burntOrange,
          'Heavy for one meal',
          'Even the smallest portion is on the high side. Have a smaller share.',
        ),
      _ => (
          Icons.help_outline_rounded,
          AppColors.lightSecondaryText,
          'Calorie fit unavailable',
          null,
        ),
    };

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- Plate verdict ----
          Row(
            children: [
              Icon(verdictIcon, size: 22, color: verdictColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  verdictTitle,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          if (verdictTip != null) ...[
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 32),
              child: Text(
                verdictTip,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.lightSecondaryText),
              ),
            ),
          ],

          // ---- Calorie gauge ----
          // Only drawn when every value it needs is present, which also
          // lets the null checks below promote the values with `!`.
          if (nutrition.portionPlateKcal != null &&
              nutrition.portionPlateKcalMin != null &&
              nutrition.portionPlateKcalMax != null &&
              nutrition.portionDishKcal != null &&
              nutrition.portionRiceKcal != null) ...[
            const SizedBox(height: 16),
            PlateCalorieGauge(
              dishKcal: nutrition.portionDishKcal!,
              riceKcal: nutrition.portionRiceKcal!,
              plateKcal: nutrition.portionPlateKcal!,
              bandMin: nutrition.portionPlateKcalMin!,
              bandMax: nutrition.portionPlateKcalMax!,
            ),
          ],

          // ---- Recommended portion (tap to apply the servings) ----
          if (nutrition.portionLabel != null) ...[
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final recommended = nutrition.recommendedServings;
                // True once the user's servings already match the suggestion.
                final applied =
                    recommended != null && recommended == currentServings;

                return Material(
                  color: FoodGroupPlate.goColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    // Not tappable when there is nothing to apply, or it is
                    // already applied.
                    onTap: (recommended == null || applied)
                        ? null
                        : () => onUseServings(recommended),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          const Icon(Icons.rice_bowl_outlined,
                              size: 20, color: FoodGroupPlate.goColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recommended for you',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.lightSecondaryText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  nutrition.portionLabel!,
                                  style: theme.textTheme.bodyMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                if (recommended != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    applied
                                        ? 'Servings set to $recommended'
                                        : 'Tap to set servings to $recommended',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: applied
                                          ? AppColors.olive
                                          : AppColors.burntOrange,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (recommended != null)
                            Icon(
                              applied
                                  ? Icons.check_circle_rounded
                                  : Icons.touch_app_outlined,
                              size: 20,
                              color: applied
                                  ? AppColors.olive
                                  : AppColors.burntOrange,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],

          // ---- Food group breakdown (dish only) ----
          if (nutrition.foodGroupProportions != null) ...[
            const SizedBox(height: 18),
            Text(
              'Food groups in the dish (rice not included)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.lightSecondaryText,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                FoodGroupPlate(
                  goPercent: nutrition.goPercent,
                  growPercent: nutrition.growPercent,
                  glowPercent: nutrition.glowPercent,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Groups at 0% are left out of the legend, matching
                      // the plate, which skips empty wedges.
                      if (nutrition.goPercent > 0) ...[
                        FoodGroupLegend(
                          color: FoodGroupPlate.goColor,
                          label: 'Go ${nutrition.goPercent.toStringAsFixed(0)}%',
                        ),
                        const SizedBox(height: 6),
                      ],
                      if (nutrition.growPercent > 0) ...[
                        FoodGroupLegend(
                          color: FoodGroupPlate.growColor,
                          label: 'Grow ${nutrition.growPercent.toStringAsFixed(0)}%',
                        ),
                        const SizedBox(height: 6),
                      ],
                      if (nutrition.glowPercent > 0)
                        FoodGroupLegend(
                          color: FoodGroupPlate.glowColor,
                          label: 'Glow ${nutrition.glowPercent.toStringAsFixed(0)}%',
                        ),
                    ],
                  ),
                ),
              ],
            ),
            // A balanced dish gets a plain check. An unbalanced one gets a
            // highlighted tip box so it stands out.
            if (nutrition.foodGroupAdequate != null) ...[
              const SizedBox(height: 12),
              if (nutrition.foodGroupAdequate!)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: AppColors.olive,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _foodGroupMessage(nutrition),
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.burntOrange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 18,
                        color: AppColors.burntOrange,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _foodGroupMessage(nutrition),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ] else ...[
            const SizedBox(height: 10),
            Text(
              'Not enough classified ingredients to show a food-group breakdown.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: AppColors.lightSecondaryText),
            ),
          ],
        ],
      ),
    );
  }

  // Picks the food-group message: praise if balanced, otherwise the
  // server's specific hint, otherwise a generic tip.
  static String _foodGroupMessage(NutritionAdequacyModel n) {
    if (n.foodGroupAdequate == true) {
      return 'Good balance of protein (Grow) and vegetables (Glow).';
    }

    // Specific hint from the server: the optional ingredient in this
    // recipe that balances the dish.
    final hint = n.addonHint;
    if (hint != null) return hint;

    // Generic fallback when no add-on in this recipe can fix it.
    return n.growShareOfUlam < 25
        ? 'Low in protein. Add an egg, tofu or fish to balance it.'
        : 'Mostly protein. Add vegetables on the side to balance it.';
  }
}