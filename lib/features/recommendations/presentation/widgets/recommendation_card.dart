import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/features/recommendations/data/models/recommendation_model.dart';

// One recommended meal in the list: image, name, score, how much of it the
// user can already make, any ingredient adaptations, and the estimated cost.
// It has no state, so the screen passes in the data and the tap action.
class RecommendationCard extends StatelessWidget {
  final RecommendationModel recommendation;
  final VoidCallback onTap;

  const RecommendationCard({
    super.key,
    required this.recommendation,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meal = recommendation.meal;
    final adaptation = recommendation.adaptation;
     // null when there is nothing worth showing for this meal.
    final nutritionBadge = _nutritionBadge(recommendation);

    // The shadow sits on an outer Container because the Material below clips
    // its content, which would cut the shadow off.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Meal image, with the recommended badge on top of it.
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 96,
                    height: 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Spinner while the image loads, and the placeholder
                        // icon if there is no image or it fails to load.
                        meal.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: meal.imageUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) =>
                                    _imagePlaceholder(),
                                errorWidget: (context, url, error) =>
                                    _placeholderImage(),
                              )
                            : _placeholderImage(),

                        // Recommended badge
                        Positioned(
                          top: 7,
                          left: 7,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                // Content
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Meal name and score
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              meal.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _ScoreBadge(
                            label: recommendation.displayHybridScore,
                          ),
                        ],
                      ),

                      // Plate-level nutrition badge (dish + rice)
                      if (nutritionBadge != null) ...[
                        const SizedBox(height: 6),
                        nutritionBadge,
                      ],

                      const SizedBox(height: 6),

                      // Coverage information
                      Row(
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 14,
                            color: AppColors.lightSecondaryText,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              '${recommendation.displayCoveragePercent} ingredients on hand',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.lightSecondaryText,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Coverage progress
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          // The percentage arrives as display text, so it is
                          // converted back to a 0 to 1 value for the bar.
                          value: _coverageValue(
                            recommendation.displayCoveragePercent,
                          ),
                          minHeight: 5,
                          backgroundColor:
                              AppColors.burntOrange.withValues(alpha: 0.1),
                          color: AppColors.olive,
                        ),
                      ),

                      // Adaptations: only shown if the recipe had to be
                      // changed to fit what the user has. Each chip appears
                      // only when its count is above zero.
                      if (adaptation.hasAdaptations) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (adaptation.substitutedIngredients.isNotEmpty)
                              _AdaptationChip(
                                icon: Icons.swap_horiz_rounded,
                                label:
                                    '${adaptation.substitutedIngredients.length} substituted',
                                color: AppColors.olive,
                              ),
                            if (adaptation.insufficientIngredients.isNotEmpty)
                              _AdaptationChip(
                                icon: Icons.warning_amber_rounded,
                                label:
                                    '${adaptation.insufficientIngredients.length} low stock',
                                color: AppColors.burntOrange,
                              ),
                            if (adaptation.omittedIngredients.isNotEmpty)
                              _AdaptationChip(
                                icon: Icons.remove_circle_outline_rounded,
                                label:
                                    '${adaptation.omittedIngredients.length} omitted',
                                color: AppColors.lightSecondaryText,
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 10),

                      // Bottom row: estimated cost, and an arrow showing the
                      // card opens the details.
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.burntOrange.withValues(
                                alpha: 0.08,
                              ),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.payments_outlined,
                                  size: 14,
                                  color: AppColors.burntOrange,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  formatPeso(meal.estimatedCost),
                                  style: const TextStyle(
                                    color: AppColors.burntOrange,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.burntOrange,
                            size: 24,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // One small badge from the plate-level (dish + rice) verdict.
  // Staples and unavailable data show no badge.
  Widget? _nutritionBadge(RecommendationModel r) {
    final n = r.nutrition;
    if (n.isStaple || n.isUnavailable) return null;

    if (n.isPortionBalanced) {
      return const _NutritionBadge(
        icon: Icons.eco_rounded,
        label: 'Balanced with rice',
        color: AppColors.olive,
      );
    }
    if (n.portionBelow) {
      return const _NutritionBadge(
        icon: Icons.add_circle_outline_rounded,
        label: 'Light, add a side',
        color: AppColors.burntOrange,
      );
    }
    if (n.portionAbove) {
      return const _NutritionBadge(
        icon: Icons.restaurant_rounded,
        label: 'Hearty, go easy on rice',
        color: AppColors.burntOrange,
      );
    }
    return null;
  }

  // Turns display text like "75%" into 0.75 by stripping everything except
  // digits and dots. Falls back to 0 if it can't be parsed, and clamps to
  // the 0 to 1 range the progress bar accepts.
  double _coverageValue(String value) {
    final percentage =
        double.tryParse(value.replaceAll(RegExp(r'[^0-9.]'), ''));

    if (percentage == null) return 0;

    return (percentage / 100).clamp(0.0, 1.0);
  }

  // Shown while the image is loading.
  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.burntOrange.withValues(alpha: 0.08),
      child: const Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.burntOrange,
          ),
        ),
      ),
    );
  }

  // Shown when the meal has no image, or the image fails to load.
  Widget _placeholderImage() {
    return Container(
      color: AppColors.burntOrange.withValues(alpha: 0.1),
      child: const Icon(
        Icons.restaurant_menu_outlined,
        size: 34,
        color: AppColors.burntOrange,
      ),
    );
  }
}

// The orange score pill next to the meal name.
class _ScoreBadge extends StatelessWidget {
  final String label;

  const _ScoreBadge({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.burntOrange,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: AppColors.burntOrange.withValues(alpha: 0.22),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 13,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// Small outlined badge for the nutrition verdict. The icon, label and color
// are passed in, so one widget covers all three verdicts.
class _NutritionBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _NutritionBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Tinted background and border built from the given color, so the badge
    // matches whatever color it is given.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// Small chip showing how many ingredients were substituted, low in stock,
// or omitted. Same idea as _NutritionBadge, but a little lighter.
class _AdaptationChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _AdaptationChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: color.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}