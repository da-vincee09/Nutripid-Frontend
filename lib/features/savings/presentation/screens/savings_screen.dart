import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/features/savings/data/models/savings_summary_model.dart';
import 'package:meal_recommendation_app/features/savings/presentation/providers/savings_provider.dart';
import 'package:meal_recommendation_app/features/savings/presentation/widgets/savings_daily_list.dart';
import 'package:meal_recommendation_app/features/savings/presentation/widgets/savings_verdict_card.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';

// Shows whether the user is on track to save money, based on their planned
// meals, for either this week or this month. It is a ConsumerStatefulWidget
// because it keeps the selected period as local state.
class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});

  @override
  ConsumerState<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends ConsumerState<SavingsScreen> {
  // The period lives here and is passed to the controller on each load.
  SavingsPeriod _period = SavingsPeriod.week;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void initState() {
    super.initState();
    // Loads after the first frame, because a provider shouldn't be changed
    // while the widget tree is still being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  // Returns the future so RefreshIndicator can keep its spinner visible
  // until the new data arrives.
  Future<void> _load() {
    return ref.read(savingsControllerProvider.notifier).load(_period);
  }

  // Ignores a tap on the tab that is already selected, so it doesn't
  // trigger a pointless reload.
  void _changePeriod(SavingsPeriod period) {
    if (period == _period) return;
    setState(() => _period = period);
    _load();
  }

  // Used inside sentences, such as "Full week estimate".
  String get _periodLabel => _period == SavingsPeriod.week ? 'week' : 'month';

  // Formats the date range as "Jan 5 to Jan 11".
  String _rangeLabel(DateTime a, DateTime b) =>
      '${_months[a.month - 1]} ${a.day} to ${_months[b.month - 1]} ${b.day}';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(savingsControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Can I Save?',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // Stays on screen while the content below loads or changes.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _PeriodTabs(selected: _period, onChanged: _changePeriod),
          ),
          Expanded(
            // One branch per state of the provider: loading, failed, or loaded.
            child: state.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.burntOrange),
              ),
              error: (error, _) => _Message(
                icon: Icons.error_outline,
                text: friendlyErrorMessage(error),
                onRetry: _load,
              ),
              data: (summary) {
                // null means nothing has been loaded yet (the state before
                // the first load), so the spinner is shown.
                if (summary == null) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.burntOrange,
                    ),
                  );
                }
                // Nothing to compare without planned meals, so the user is
                // pointed to the planner instead.
                if (!summary.hasPlannedMeals) {
                  return const _Message(
                    icon: Icons.event_note_outlined,
                    text: 'No planned meals in this period yet.\n'
                        'Add meals to your planner to see how much you can '
                        'save.',
                  );
                }
                // Pull down to reload the current period.
                return RefreshIndicator(
                  color: AppColors.burntOrange,
                  onRefresh: _load,
                  child: _buildContent(summary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(SavingsSummaryModel summary) {
    final theme = Theme.of(context);
    // Keeps the last items clear of the phone's navigation bar.
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return ListView(
      // Lets pull-to-refresh work even when the content is too short to scroll.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottomInset),
      children: [
        Text(
          _rangeLabel(summary.startDate, summary.endDate),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        // The main answer: whether the user is saving or overspending so far.
        SavingsVerdictCard(summary: summary, periodLabel: _periodLabel),
        // The projection can be missing from the response, so its card only
        // appears when there is one.
        if (summary.projection != null) ...[
          const SizedBox(height: 12),
          _ProjectionCard(
            projection: summary.projection!,
            periodLabel: _periodLabel,
          ),
        ],
        const SizedBox(height: 28),
        Text('Day by day', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        SavingsDailyList(days: summary.daily),
        const SizedBox(height: 16),
        // The figures are estimates, so the user is told they may differ.
        Text(
          'Based on your planned meals and the estimated cost of each '
          'meal. Actual prices may differ.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

// Two text tabs with an underline indicator. It keeps no state, so the
// screen passes in the selected period and gets changes through onChanged.
class _PeriodTabs extends StatelessWidget {
  final SavingsPeriod selected;
  final ValueChanged<SavingsPeriod> onChanged;

  const _PeriodTabs({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // The divider is drawn behind the tabs along the bottom edge, so the
    // selected tab's orange underline sits on top of it.
    return Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Divider(height: 1),
        ),
        Row(
          children: [
            _tab(context, 'This week', SavingsPeriod.week),
            _tab(context, 'This month', SavingsPeriod.month),
          ],
        ),
      ],
    );
  }

  // One tab. A transparent underline is used for the unselected tab so
  // both tabs keep the same height.
  Widget _tab(BuildContext context, String label, SavingsPeriod value) {
    final theme = Theme.of(context);
    final isSelected = selected == value;

    return Expanded(
      child: InkWell(
        onTap: () => onChanged(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? AppColors.burntOrange : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: isSelected
                  ? AppColors.burntOrange
                  : theme.textTheme.bodySmall?.color,
            ),
          ),
        ),
      ),
    );
  }
}

// Estimate for the whole period if the user plans every remaining meal the
// same way. Shown as "saved" in green or "over" in orange.
class _ProjectionCard extends StatelessWidget {
  final SavingsProjectionModel projection;
  final String periodLabel;

  const _ProjectionCard({
    required this.projection,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Zero counts as saved. A negative value means the plan goes over budget.
    final positive = projection.projectedSavings >= 0;
    final accent = positive ? AppColors.green : AppColors.burntOrange;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        // IntrinsicHeight lets the colored bar stretch to the full height
        // of the text next to it.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thin accent bar on the left edge.
              Container(
                width: 3,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Full $periodLabel estimate',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      // The sign is dropped for the "over" case, since the
                      // word already says it is a negative amount.
                      positive
                          ? '${formatPeso(projection.projectedSavings)} saved'
                          : '${formatPeso(-projection.projectedSavings)} over',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'If you plan all ${projection.meals} meals '
                      '(${projection.days} days) like this',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Centered icon and text for states with nothing to list: errors and the
// empty case. The Retry button only appears when onRetry is given.
class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  const _Message({required this.icon, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.textTheme.bodySmall?.color),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}