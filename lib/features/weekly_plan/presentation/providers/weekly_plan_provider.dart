import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/features/meal_planner/data/models/meal_plan_entry_request.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_draft_model.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_request.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/weekly_plan_dependencies.dart';

// autoDispose: leaving the screen discards the unsaved draft.
final weeklyPlanControllerProvider = NotifierProvider.autoDispose<
    WeeklyPlanController, AsyncValue<WeeklyPlanDraftModel?>>(
  WeeklyPlanController.new,
);

// Holds the draft weekly plan while the user reviews it. The state is
// AsyncValue<WeeklyPlanDraftModel?>, where null means no draft has been
// generated yet.
class WeeklyPlanController extends Notifier<AsyncValue<WeeklyPlanDraftModel?>> {

  // Starts empty. Nothing is requested until the screen calls generate().  
  @override
  AsyncValue<WeeklyPlanDraftModel?> build() => const AsyncData(null);

  // Asks the backend for a fresh draft (also used for "Regenerate").
  Future<void> generate({
    required DateTime startDate,
    required int days,
  }) async {
    // Shows the loading state first, which also replaces any previous draft.
    state = const AsyncLoading();
    try {
      final repository = ref.read(weeklyPlanRepositoryProvider);
      final draft = await repository.generate(
        WeeklyPlanGenerateRequest(startDate: startDate, days: days),
      );
      state = AsyncData(draft);
    } catch (e, st) {
      // The screen turns this error into a message with a retry option.
      state = AsyncError(e, st);
    }
  }

  // Replaces one slot's meal with a chosen alternative (local only).
  void swapSlot(int index, AlternativeMealModel alternative) {
    final draft = state.value;
    // Nothing to swap if there is no draft.
    if (draft == null) return;
    // withSwap returns a new draft instead of changing the old one, so the
    // state change is picked up and the screen rebuilds.
    state = AsyncData(draft.withSwap(index, alternative));
  }

  // Saves the draft into the meal planner.
  Future<WeeklyPlanAcceptResult> accept({bool replaceExisting = false}) async {
    final draft = state.value;
    // Accepting without a draft is a programming mistake, not a user error,
    // so it throws instead of failing quietly.
    if (draft == null) {
      throw StateError('No draft plan to accept.');
    }

    final repository = ref.read(weeklyPlanRepositoryProvider);
    // Turns each slot into a meal planner entry, using the current meals so
    // any swaps are included.
    return repository.accept(
      WeeklyPlanAcceptRequest(
        entries: draft.slots
            .map(
              (slot) => MealPlanEntryCreateRequest(
                mealId: slot.meal.id,
                plannedDate: slot.plannedDate,
                mealSlot: slot.mealSlot,
              ),
            )
            .toList(),
        // When true, the server replaces entries already planned for these
        // dates instead of adding to them.
        replaceExisting: replaceExisting,
      ),
    );
  }
}