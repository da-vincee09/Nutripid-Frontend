import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/core/widgets/confirm_dialog.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/widgets/day_stab_strip.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_draft_model.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/providers/weekly_plan_provider.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/widgets/swap_meal_sheet.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/widgets/weekly_plan_loading_state.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/widgets/weekly_plan_slot_card.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/widgets/weekly_plan_summary_card.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';

// Shows a suggested meal plan for the rest of the viewed week. The user can
// swap meals, shuffle for a new draft, and accept it into their planner.
// It keeps local state (selected day, accepting flag), so it is a
// ConsumerStatefulWidget.
class WeeklyPlanDraftScreen extends ConsumerStatefulWidget {
  // Monday of the week shown in the meal planner.
  final DateTime weekStart;

  const WeeklyPlanDraftScreen({super.key, required this.weekStart});

  @override
  ConsumerState<WeeklyPlanDraftScreen> createState() =>
      _WeeklyPlanDraftScreenState();
}

class _WeeklyPlanDraftScreenState extends ConsumerState<WeeklyPlanDraftScreen> {
  // Display order of the slots within a day, plus their labels and icons.
  static const _slotOrder = ['breakfast', 'lunch', 'dinner'];
  static const _slotLabels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
  };
  static const _slotIcons = {
    'breakfast': Icons.free_breakfast_outlined,
    'lunch': Icons.lunch_dining_outlined,
    'dinner': Icons.dinner_dining_outlined,
  };

  // The date range to plan, worked out once in initState.
  late DateTime _firstDay;
  late int _days;
  late DateTime _selectedDay;
  // True while accept is running, so the buttons can be disabled.
  bool _isAccepting = false;

  @override
  void initState() {
    super.initState();

    // Dates are reduced to midnight so only the day is compared, not the time.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = DateTime(
      widget.weekStart.year,
      widget.weekStart.month,
      widget.weekStart.day,
    );
    final weekEnd = weekStart.add(const Duration(days: 6));

    // Plan from today onward within the viewed week (past slots are
    // skipped by the backend anyway).
    _firstDay = weekStart.isBefore(today) ? today : weekStart;
    // Inclusive count of days left in the week. Zero or less means the
    // whole week is in the past.
    _days = weekEnd.difference(_firstDay).inDays + 1;
    _selectedDay = _firstDay;

    // Only generates if there is something left to plan. Runs after the
    // first frame, because a provider shouldn't be changed while the widget
    // tree is still being built.
    if (_days >= 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
    }
  }

  // Also used by Shuffle and Retry, which just request a new draft.
  void _generate() {
    ref.read(weeklyPlanControllerProvider.notifier).generate(
          startDate: _firstDay,
          days: _days,
        );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Opens the alternatives sheet for one slot and applies the chosen meal.
  Future<void> _swap(WeeklyPlanDraftModel draft, PlannedSlotModel slot) async {
    final chosen = await showSwapMealSheet(
      context,
      alternatives: draft.alternatives,
      currentMealId: slot.meal.id,
    );

    // The user closed the sheet without choosing.
    if (chosen == null) return;

    // The controller swaps by position, so the slot's index is looked up.
    final index = draft.slots.indexOf(slot);
    if (index < 0) return;

    ref.read(weeklyPlanControllerProvider.notifier).swapSlot(index, chosen);
  }

  // Saves the draft into the planner. Slots that already hold the user's
  // own meals are skipped first, and the user is asked before replacing them.
  Future<void> _accept() async {
    setState(() => _isAccepting = true);
    final controller = ref.read(weeklyPlanControllerProvider.notifier);

    try {
      // First attempt: fills empty slots only
      var result = await controller.accept();
      var anySaved = result.savedCount > 0;

      // Some slots already had the user's own meals: ask before replacing.
      if (result.skippedCount > 0 && mounted) {
        final replace = await showConfirmDialog(
          context,
          title: 'Replace existing meals?',
          message:
              '${result.skippedCount} slot(s) already have a meal in your '
              'planner. Replace them with the suggested ones?',
        );

        // Second attempt, only if the user agreed.
        if (replace == true) {
          result = await controller.accept(replaceExisting: true);
          anySaved = anySaved || result.savedCount > 0;
        }
      }

      // The screen may have been closed while the requests were running.
      if (!mounted) return;

      // The result tells the planner screen whether anything changed, so it
      // knows whether to reload.
      if (anySaved) {
        Navigator.of(context).pop(true);
      } else {
        context.showSuccessSnackBar('Kept your existing meals');
        Navigator.of(context).pop(false);
      }
    } catch (e) {
      // accept() doesn't put errors in the controller state, so they are
      // caught and shown here.
      if (mounted) context.showErrorSnackBar('$e');
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(weeklyPlanControllerProvider);
    final draft = state.value;
    // Disables the bottom buttons while generating or accepting.
    final isBusy = state.isLoading || _isAccepting;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Suggested Week Plan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // A week that is already over has nothing to plan, so a message is
      // shown instead of the normal states.
      body: _days < 1
          ? const _Message(
              icon: Icons.event_busy_outlined,
              text: 'This week has already passed. Pick the current or a '
                  'future week to get a suggested plan.',
            )
          // One branch per state of the provider: loading, failed, or loaded.
          : state.when(
              loading: () => const WeeklyPlanLoadingState(),
              error: (error, _) => _Message(
                icon: Icons.error_outline,
                text: friendlyErrorMessage(error),
                onRetry: _generate,
              ),
              data: (draft) {
                // null is the state before the first generate() finishes.
                if (draft == null) return const WeeklyPlanLoadingState();
                return _buildDraft(draft);
              },
            ),
      // No buttons when there is nothing to plan.
      bottomNavigationBar:
          _days < 1 ? null : _buildBottomBar(isBusy: isBusy, hasDraft: draft != null),
    );
  }

  // Shuffle on the left (smaller), Accept Plan on the right (twice as wide).
  Widget _buildBottomBar({required bool isBusy, required bool hasDraft}) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Shuffle requests a whole new draft, replacing any swaps made.
            Expanded(
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : _generate,
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                ),
                icon: const Icon(Icons.shuffle, size: 18),
                // Kept on one line so a narrow screen shortens it with an
                // ellipsis instead of wrapping.
                label: const Text(
                  'Shuffle',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Needs a draft to accept, and is disabled while busy.
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: (isBusy || !hasDraft) ? null : _accept,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isAccepting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Accept Plan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Summary card, day tabs, and the meals for the selected day.
  Widget _buildDraft(WeeklyPlanDraftModel draft) {
    final days = List.generate(
      _days,
      (i) => _firstDay.add(Duration(days: i)),
    );

    return Column(
      children: [
        WeeklyPlanSummaryCard(draft: draft),
        DayTabStrip(
          days: days,
          selectedDay: _selectedDay,
          // Lets the strip mark which days have suggested meals.
          daysWithEntries: draft.slotsByDay.keys.toSet(),
          onDaySelected: (day) => setState(() => _selectedDay = day),
        ),
        const SizedBox(height: 4),
        Expanded(child: _buildSlotsList(draft)),
      ],
    );
  }

  // The selected day's meals in breakfast, lunch, dinner order, each under
  // its own heading.
  Widget _buildSlotsList(WeeklyPlanDraftModel draft) {
    // Sorted by position in _slotOrder, since the draft's order isn't
    // guaranteed to be by meal time.
    final slotsForDay = draft.slots
        .where((s) => _isSameDay(s.plannedDate, _selectedDay))
        .toList()
      ..sort(
        (a, b) => _slotOrder
            .indexOf(a.mealSlot)
            .compareTo(_slotOrder.indexOf(b.mealSlot)),
      );

    if (slotsForDay.isEmpty) {
      return const _Message(
        icon: Icons.event_note_outlined,
        text: 'No meals suggested for this day.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        for (final slot in slotsForDay) ...[
          // Slot heading. Falls back to a generic icon and the raw name if
          // the slot isn't one of the three known ones.
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 10),
            child: Row(
              children: [
                Icon(
                  _slotIcons[slot.mealSlot] ?? Icons.restaurant_outlined,
                  size: 18,
                  color: AppColors.burntOrange,
                ),
                const SizedBox(width: 8),
                Text(
                  _slotLabels[slot.mealSlot] ?? slot.mealSlot,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          WeeklyPlanSlotCard(
            slot: slot,
            onSwap: () => _swap(draft, slot),
          ),
        ],
      ],
    );
  }
}

// Centered icon and text for states with nothing to list: errors and the
// empty cases. The Retry button only appears when onRetry is given.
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
            Icon(icon, size: 48, color: theme.colorScheme.secondary),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center),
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