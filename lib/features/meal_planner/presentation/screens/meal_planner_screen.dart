import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/core/widgets/confirm_dialog.dart';
import 'package:meal_recommendation_app/features/meal_planner/data/models/meal_plan_entry_model.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/providers/meal_planner_provider.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/widgets/day_stab_strip.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/widgets/meal_plan_entry_card.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';

class MealPlannerScreen extends ConsumerStatefulWidget {
  const MealPlannerScreen({super.key});

  @override
  ConsumerState<MealPlannerScreen> createState() => _MealPlannerScreenState();
}

class _MealPlannerScreenState extends ConsumerState<MealPlannerScreen> {
  // Monday of the week being viewed, and the day tab currently selected.
  late DateTime _weekStart;
  late DateTime _selectedDay;

  // Display order of the sections. Any other slot name goes after these.
  static const _slotOrder = ['breakfast', 'lunch', 'dinner'];
  static const _slotLabels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
  };

  @override
  void initState() {
    super.initState();
    // Start on today's week with today selected.
    final today = DateTime.now();
    _weekStart = _mondayOf(today);
    _selectedDay = DateTime(today.year, today.month, today.day);
    // Post-frame so the provider is not modified while the widget tree is
    // still building.
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadWeek());
  }

  // Strips the time, then steps back to Monday (weekday: Monday = 1).
  DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  List<DateTime> get _weekDays =>
      List.generate(7, (i) => _weekStart.add(Duration(days: i)));

  // Fetches the plan for the visible Monday–Sunday range.
  void _loadWeek() {
    ref.read(mealPlanControllerProvider.notifier).loadWeek(
          startDate: _weekStart,
          endDate: _weekStart.add(const Duration(days: 6)),
        );
  }

  void _goToPreviousWeek() {
    // Move to the first day of the new week so the selected day is always
    // inside the visible week.
    setState(() {
      _weekStart = _weekStart.subtract(const Duration(days: 7));
      _selectedDay = _weekStart;
    });
    _loadWeek();
  }

  void _goToNextWeek() {
    setState(() {
      _weekStart = _weekStart.add(const Duration(days: 7));
      _selectedDay = _weekStart;
    });
    _loadWeek();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _monthYearLabel(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  // Opens the add screen with the selected day prefilled. The screen
  // returns true when something was saved.
  Future<void> _openAddEntry() async {
    final result = await context.push<bool>(
      '/meal-planner/add',
      extra: {'date': _selectedDay},
    );
    // The screen may have been closed while the add screen was open.
    if (result == true && mounted) {
      // bottomMargin keeps the snackbar above the floating + button.
      context.showSuccessSnackBar('Added to plan', bottomMargin: 88);
    }
  }

  Future<void> _openWeeklyPlan() async {
    final result = await context.push<bool>(
      '/meal-planner/weekly-plan',
      extra: {'weekStart': _weekStart},
    );
    if (result == true && mounted) {
      // A whole week of entries was added at once, so reload the week.
      _loadWeek();
      context.showSuccessSnackBar('Weekly plan added', bottomMargin: 88);
    }
  }

  // Same screen as add, but given an existing entry it opens in edit mode.
  Future<void> _openEditEntry(MealPlanEntryModel entry) async {
    final result = await context.push<bool>(
      '/meal-planner/add',
      extra: {'entry': entry},
    );
    if (result == true && mounted) {
      context.showSuccessSnackBar('Plan updated', bottomMargin: 88);
    }
  }

  Future<void> _confirmAndDelete(MealPlanEntryModel entry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove from plan?',
      message: '${entry.meal.name} will be removed from your plan.',
    );

    if (confirmed != true) return;

    try {
      await ref.read(mealPlanControllerProvider.notifier).removeEntry(entry.id);
      if (mounted) context.showSuccessSnackBar('Removed from plan', bottomMargin: 88);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(friendlyErrorMessage(e), bottomMargin: 88);
    }
  }

  @override
  Widget build(BuildContext context) {
    // watch (not read) so the screen rebuilds when the plan changes.
    final state = ref.watch(mealPlanControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Meal Planner',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
         actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'Suggest week plan',
            onPressed: _openWeeklyPlan,
          ),
          IconButton(
            icon: const Icon(Icons.savings_outlined),
            tooltip: 'Can I save?',
            onPressed: () => context.push('/meal-planner/savings'),
          ),
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined),
            tooltip: 'Grocery List',
            // Pass the viewed week so the grocery list matches what is
            // on screen instead of defaulting to the current week.
            onPressed: () => context.push(
              '/grocery-list',
              extra: {
                'startDate': _weekStart,
                'endDate': _weekStart.add(const Duration(days: 6)),
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Week navigation: previous / month label / next.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _goToPreviousWeek,
                ),
                Text(
                  _monthYearLabel(_weekStart),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _goToNextWeek,
                ),
              ],
            ),
          ),
          // Day tabs. On error the strip is hidden, because the error
          // message below already explains what went wrong.
          state.when(
            loading: () => const SizedBox(
              height: 72,
              child: Center(child: CircularProgressIndicator()),
            ),
            // ignore: unnecessary_underscores
            error: (_, __) => const SizedBox.shrink(),
            data: (plan) {
              // Days with planned meals get a marker on their tab.
              final daysWithEntries = plan == null
                  ? <DateTime>{}
                  : plan.entriesByDay.keys.toSet();

              return DayTabStrip(
                days: _weekDays,
                selectedDay: _selectedDay,
                daysWithEntries: daysWithEntries,
                onDaySelected: (day) => setState(() => _selectedDay = day),
              );
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                message: friendlyErrorMessage(error),
                onRetry: _loadWeek,
              ),
              data: (plan) {
                if (plan == null) {
                  return const _EmptyState();
                }

                // The controller holds the whole week, so filter down to the
                // selected day here.
                final entriesForDay = plan.entries
                    .where((e) => _isSameDay(e.plannedDate, _selectedDay))
                    .toList();

                if (entriesForDay.isEmpty) {
                  return const _EmptyState();
                }

                return RefreshIndicator(
                  onRefresh: () async => _loadWeek(),
                  child: ListView(
                    // Extra bottom padding so the last card isn't hidden
                    // behind the floating + button.
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                    children: _buildSlotSections(entriesForDay),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddEntry,
        child: const Icon(Icons.add),
      ),
    );
  }

  // Groups the day's entries under Breakfast / Lunch / Dinner headings.
  List<Widget> _buildSlotSections(List<MealPlanEntryModel> entriesForDay) {
    final bySlot = <String, List<MealPlanEntryModel>>{};
    for (final entry in entriesForDay) {
      // Entries without a slot go into an "Other" group.
      final slotKey = entry.mealSlot?.toLowerCase() ?? 'other';
      bySlot.putIfAbsent(slotKey, () => []).add(entry);
    }

    // Known slots in meal order first, then any unknown slot names.
    final orderedKeys = [
      ..._slotOrder.where(bySlot.containsKey),
      ...bySlot.keys.where((k) => !_slotOrder.contains(k)),
    ];

    final widgets = <Widget>[];
    for (final key in orderedKeys) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Text(
            _slotLabels[key] ?? _capitalize(key),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
      );
      for (final entry in bySlot[key]!) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MealPlanEntryCard(
              entry: entry,
              onTap: () => _openEditEntry(entry),
              onDelete: () => _confirmAndDelete(entry),
            ),
          ),
        );
      }
    }
    return widgets;
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

// Shown when the selected day has no planned meals.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_note_outlined,
              size: 64,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text('No meals planned', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Tap + to add a meal to this day.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// Shown when loading the week fails, with a retry button.
class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}