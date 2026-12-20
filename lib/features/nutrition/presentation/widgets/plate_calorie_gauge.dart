import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/features/nutrition/presentation/widgets/food_group_plate.dart';

// Bar comparing the plate's calories (dish + rice) to the user's per-meal
// target range.
class PlateCalorieGauge extends StatelessWidget {
  final double dishKcal;
  final double riceKcal;
  final double plateKcal;
  final double bandMin;
  final double bandMax;

  const PlateCalorieGauge({
    super.key,
    required this.dishKcal,
    required this.riceKcal,
    required this.plateKcal,
    required this.bandMin,
    required this.bandMax,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The bar's full width in kcal. It leaves room past the target band
    // (and past the plate) so an over-target meal is still visible.
    final scaleMax = math.max(bandMax * 1.3, plateKcal * 1.1);

    // Converts kcal to a pixel position along the bar, kept inside it.
    double x(double kcal, double width) =>
        (kcal / scaleMax).clamp(0.0, 1.0) * width;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            const barHeight = 16.0;

            return SizedBox(
              height: barHeight + 6,
              // The layers below are drawn back to front.
              child: Stack(
                children: [
                  // Track
                  Positioned(
                    top: 3,
                    left: 0,
                    right: 0,
                    height: barHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  // Target band
                  Positioned(
                    top: 0,
                    left: x(bandMin, w),
                    width: x(bandMax, w) - x(bandMin, w),
                    height: barHeight + 6,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.olive.withValues(alpha: 0.18),
                        border: Border.all(color: AppColors.olive, width: 1.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  // Dish portion
                  Positioned(
                    top: 3,
                    left: 0,
                    width: x(dishKcal, w),
                    height: barHeight,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.burntOrange,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  // Rice portion. Starts where the dish ends, so the two
                  // stack into one bar. The right end is rounded only if
                  // the bar reaches the end of the track.
                  Positioned(
                    top: 3,
                    left: x(dishKcal, w),
                    width: x(plateKcal, w) - x(dishKcal, w),
                    height: barHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: FoodGroupPlate.goColor,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(
                            plateKcal >= scaleMax ? 8 : 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            _GaugeKey(color: AppColors.burntOrange, label: 'Dish ${dishKcal.round()} kcal'),
            _GaugeKey(
              color: FoodGroupPlate.goColor,
              label: 'Rice ${riceKcal.round()} kcal',
            ),
            _GaugeKey(
              color: AppColors.olive,
              label: 'Target ${bandMin.round()}–${bandMax.round()}',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Total ${plateKcal.round()} kcal per plate',
          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _GaugeKey extends StatelessWidget {
  final Color color;
  final String label;

  const _GaugeKey({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}