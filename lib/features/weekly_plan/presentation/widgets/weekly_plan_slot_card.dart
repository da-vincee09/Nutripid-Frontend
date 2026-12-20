import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_draft_model.dart';

// One suggested meal in the draft, with a swap button. It has no state, so
// the screen passes in the slot and the swap action.
class WeeklyPlanSlotCard extends StatelessWidget {
  final PlannedSlotModel slot;
  final VoidCallback onSwap;

  const WeeklyPlanSlotCard({
    super.key,
    required this.slot,
    required this.onSwap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meal = slot.meal;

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
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Meal image. Spinner while loading, and the placeholder icon
              // if there is no image or it fails to load.
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: meal.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: meal.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => _loading(),
                          errorWidget: (context, url, error) => _placeholder(),
                        )
                      : _placeholder(),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Wrap lets the cost and status chips drop to a second
                    // line on narrow screens.
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _CostPill(label: formatPeso(meal.estimatedCost)),
                        // Tells the user whether they can cook it from their
                        // pantry or need to buy ingredients first.
                        slot.usesPantry
                            ? const _StatusChip(
                                icon: Icons.check_circle_outline_rounded,
                                label: 'Pantry-ready',
                                color: AppColors.olive,
                              )
                            : const _StatusChip(
                                icon: Icons.shopping_basket_outlined,
                                label: 'Needs shopping',
                                color: AppColors.lightSecondaryText,
                              ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Round tinted button that opens the swap sheet.
              IconButton(
                tooltip: 'Swap meal',
                onPressed: onSwap,
                icon: const Icon(Icons.swap_horiz_rounded),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.burntOrange,
                  backgroundColor:
                      AppColors.burntOrange.withValues(alpha: 0.1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Shown while the image is loading.
  Widget _loading() {
    return Container(
      color: AppColors.burntOrange.withValues(alpha: 0.08),
      child: const Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.burntOrange,
          ),
        ),
      ),
    );
  }

  // Shown when the meal has no image, or the image fails to load.
  Widget _placeholder() {
    return Container(
      color: AppColors.burntOrange.withValues(alpha: 0.1),
      child: const Icon(
        Icons.restaurant_menu_outlined,
        size: 30,
        color: AppColors.burntOrange,
      ),
    );
  }
}

// Orange pill showing the meal's estimated cost.
class _CostPill extends StatelessWidget {
  final String label;

  const _CostPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.burntOrange.withValues(alpha: 0.08),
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
            label,
            style: const TextStyle(
              color: AppColors.burntOrange,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// Small chip for the pantry status. The icon, label and color are passed in,
// so one widget covers both "Pantry-ready" and "Needs shopping".
class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // Tinted background and border built from the given color, so the chip
    // matches whatever color it is given.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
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