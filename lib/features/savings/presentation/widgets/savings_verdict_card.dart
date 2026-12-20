import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/features/savings/data/models/savings_summary_model.dart';

// Hero card: the verdict, the amount saved, and cost vs budget.
class SavingsVerdictCard extends StatelessWidget {
  final SavingsSummaryModel summary;
  final String periodLabel;

  const SavingsVerdictCard({
    super.key,
    required this.summary,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // The verdict decides the color, headline and caption. Each case assigns
    // all three, and the compiler checks that none is left unset.
    final Color accent;
    final String title;
    final String caption;

    switch (summary.verdict) {
      case SavingsVerdict.saving:
        accent = AppColors.green;
        title = 'Yes, you can save!';
        caption = 'saved this $periodLabel';
      case SavingsVerdict.onBudget:
        accent = AppColors.burntOrange;
        title = 'Right on budget';
        caption = 'difference from your budget';
      case SavingsVerdict.overBudget:
        accent = AppColors.burntOrange;
        title = 'Over budget';
        caption = 'over your budget this $periodLabel';
    }

    // Fraction of the budget spent. A budget of zero or less would divide by
    // zero, so it counts as 0 spent.
    final spent = summary.budgetTotal <= 0
        ? 0.0
        : summary.estimatedCostTotal / summary.budgetTotal;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(color: accent),
            ),
            const SizedBox(height: 12),
            // Shown without a sign. The title and caption already say
            // whether it is saved or over.
            Text(
              formatPeso(summary.totalSavings.abs()),
              style: theme.textTheme.displaySmall?.copyWith(color: accent),
            ),
            const SizedBox(height: 4),
            Text(caption, style: theme.textTheme.bodySmall),
            const SizedBox(height: 20),
            // Progress bar is capped at full, so going over budget doesn't
            // overflow it. The text below still shows the real percentage.
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: LinearProgressIndicator(
                value: spent.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: theme.dividerColor,
                color: accent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Spent ${(spent * 100).toStringAsFixed(0)}% of your budget',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            // Three equal-width columns with the raw figures.
            Row(
              children: [
                _Stat(
                  label: 'Estimated cost',
                  value: formatPeso(summary.estimatedCostTotal),
                ),
                _Stat(
                  label: 'Your budget',
                  value: formatPeso(summary.budgetTotal),
                ),
                _Stat(label: 'Meals', value: '${summary.plannedMeals}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Small label-over-value pair used in the bottom row. Expanded makes each
// one take an equal share of the width, and long text is cut off with an
// ellipsis instead of wrapping.
class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}