import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/features/savings/data/models/savings_summary_model.dart';

// One row per day showing meals planned and the amount saved or overspent.
class SavingsDailyList extends StatelessWidget {
  final List<DailySavingsModel> days;

  const SavingsDailyList({super.key, required this.days});

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            // A divider goes between rows, but not after the last one.
            for (var i = 0; i < days.length; i++) ...[
              _DayRow(day: days[i]),
              if (i != days.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}

// A single day: weekday and date on the left, meal count and cost in the
// middle, and the saved or over amount on the right.
class _DayRow extends StatelessWidget {
  final DailySavingsModel day;

  const _DayRow({required this.day});

  // Compares year, month and day only, so the time of day doesn't matter.
  bool get _isToday {
    final now = DateTime.now();
    return day.date.year == now.year &&
        day.date.month == now.month &&
        day.date.day == now.day;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasMeals = day.plannedMeals > 0;
    // Today's weekday and date are tinted orange. null keeps the default color.
    final highlight = _isToday ? AppColors.burntOrange : null;

    // Zero counts as saved, same as the projection card.
    final amountColor =
        day.savings >= 0 ? AppColors.green : AppColors.burntOrange;
    // Always shows an explicit sign: "+" when saved, "-" when over.
    final amountText = day.savings >= 0
        ? '+${formatPeso(day.savings)}'
        : '-${formatPeso(-day.savings)}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // Status bar: green if saved, orange if over, hidden on empty days.
          // It is kept transparent instead of removed so rows stay aligned.
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: hasMeals ? amountColor : Colors.transparent,
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          const SizedBox(width: 12),
          // Weekday over day number. The fixed width keeps the columns
          // lined up across rows.
          SizedBox(
            width: 40,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // DateTime.weekday runs 1 (Monday) to 7 (Sunday).
                  SavingsDailyList._weekdays[day.date.weekday - 1],
                  style: theme.textTheme.bodySmall?.copyWith(color: highlight),
                ),
                Text(
                  '${day.date.day}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: highlight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Days with no planned meals show a short message instead of costs.
          Expanded(
            child: hasMeals
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${day.plannedMeals} '
                        '${day.plannedMeals == 1 ? 'meal' : 'meals'} planned',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      // Estimated cost of the plan against that day's budget.
                      Text(
                        'Cost ${formatPeso(day.estimatedCost)} '
                        'of ${formatPeso(day.budget)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  )
                : Text('No meals planned', style: theme.textTheme.bodySmall),
          ),
          // No amount on empty days, since there is nothing to compare.
          if (hasMeals)
            Text(
              amountText,
              style: theme.textTheme.titleSmall?.copyWith(color: amountColor),
            ),
        ],
      ),
    );
  }
}