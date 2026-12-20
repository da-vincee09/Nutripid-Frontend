import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/core/utils/currency_utils.dart';
import 'package:meal_recommendation_app/core/widgets/confirm_dialog.dart';
import 'package:meal_recommendation_app/features/meal_planner/data/models/meal_plan_entry_model.dart';
import 'package:meal_recommendation_app/features/meal_planner/data/models/meal_plan_entry_request.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/providers/meal_planner_provider.dart';
import 'package:meal_recommendation_app/features/meals/data/models/meal_model.dart';
import 'package:meal_recommendation_app/features/meals/presentation/providers/meal_provider.dart';
import 'package:meal_recommendation_app/core/constants/meal_planner_constants.dart';

// One screen for both adding a new plan entry and editing an existing one.
// Passing existingEntry switches it to edit mode.
class AddEditMealPlanEntryScreen extends ConsumerStatefulWidget {
  final DateTime? initialDate;
  final MealPlanEntryModel? existingEntry;

  const AddEditMealPlanEntryScreen({
    super.key,
    this.initialDate,
    this.existingEntry,
  });

  bool get isEditing => existingEntry != null;

  @override
  ConsumerState<AddEditMealPlanEntryScreen> createState() =>
      _AddEditMealPlanEntryScreenState();
}

class _AddEditMealPlanEntryScreenState extends ConsumerState<AddEditMealPlanEntryScreen> {
  late DateTime _selectedDate;
  String? _selectedSlot;
  String? _selectedMealId;
  String _mealSearchQuery = '';
  int _servings = 1;
  // True once the user changes servings by hand, so the auto-suggested
  // servings never overwrite their choice.
  bool _servingsTouched = false;
  bool _isSaving = false;

  static const _maxServings = 20;
  static const _slots = ['breakfast', 'lunch', 'dinner'];
  static const _slotLabels = {
    'breakfast': 'Breakfast',
    'lunch': 'Lunch',
    'dinner': 'Dinner',
  };

  @override
  void initState() {
    super.initState();

    // Prefill from the existing entry when editing, otherwise fall back to
    // the date passed in, then to today.
    final entry = widget.existingEntry;
    _selectedDate = entry?.plannedDate ?? widget.initialDate ?? DateTime.now();
    _selectedSlot = entry?.mealSlot?.toLowerCase();
    _selectedMealId = entry?.meal.id;
    _servings = entry?.servings ?? 1;

    // Post-frame so the provider is not modified while the widget tree is
    // still building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mealControllerProvider.notifier).loadMeals();
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);

    // The picker can't start before firstDate, so an old entry's past date
    // is moved to today to avoid an assertion error.
    final initial = _selectedDate.isBefore(todayOnly) ? todayOnly : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: todayOnly,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if(picked != null) {
      setState(() {
        _selectedDate = picked;

        // If the user picks today and the chosen slot has already passed
        // (e.g. breakfast in the afternoon), clear the slot.
        if(_selectedSlot != null &&
          !isDateBeforeToday(picked) &&
          picked.year == now.year &&
          picked.month == now.month &&
          picked.day == now.day &&
          isSlotPastToday(_selectedSlot!)) {
            _selectedSlot = null;
          }
      });
    }
  }

  Future<void> _save() async {
    if (_selectedMealId == null) {
      context.showErrorSnackBar('Please select a meal');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(mealPlanControllerProvider.notifier);

      if (widget.isEditing) {
        // The update request has no mealId, so the meal itself can't be
        // changed when editing. Only date, slot and servings are saved.
        await controller.updateEntry(
          widget.existingEntry!.id,
          MealPlanEntryUpdateRequest(
            plannedDate: _selectedDate,
            mealSlot: _selectedSlot,
            servings: _servings,
          ),
        );
      } else {
        await controller.addEntry(
          MealPlanEntryCreateRequest(
            mealId: _selectedMealId!,
            plannedDate: _selectedDate,
            mealSlot: _selectedSlot,
            servings: _servings,
          ),
        );
      }

      // Returning true tells the previous screen to refresh its list.
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) context.showErrorSnackBar(friendlyErrorMessage(e));
    } finally {
      // Always re-enable the button, whether saving worked or failed.
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove from plan?',
      message: 'This meal will be removed from your plan.',
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(mealPlanControllerProvider.notifier)
          .removeEntry(widget.existingEntry!.id);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) context.showErrorSnackBar('Failed to remove: $e');
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mealsState = ref.watch(mealControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Planned Meal' : 'Add to Plan',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          // Delete only makes sense for an entry that already exists.
          if (widget.isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              onPressed: _isSaving ? null : _delete,
            ),
        ],
      ),
      body: Column(
        children: [
          // Form fields stay fixed at the top while the meal list below
          // scrolls.
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Date', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(_formatDate(_selectedDate)),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Meal Slot', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _slots.map((slot) {
                    // Slots that already passed today are disabled.
                    final now = DateTime.now();
                    final isToday = _selectedDate.year == now.year && 
                      _selectedDate.month == now.month && 
                      _selectedDate.day == now.day;
                    final isPastSlot = isToday && isSlotPastToday(slot);

                    final isSelected = _selectedSlot == slot;
                    return ChoiceChip(
                      label: Text(_slotLabels[slot]!),
                      selected: isSelected,
                      // null disables the chip. Tapping the selected chip
                      // again clears it, since the slot is optional.
                      onSelected: isPastSlot
                        ? null
                        : (_) => setState(
                            () => _selectedSlot = isSelected ? null : slot,
                          ),
                      labelStyle: isPastSlot
                        ? TextStyle(color: theme.disabledColor)
                        : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text('Servings', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Buttons are disabled at the min (1) and max limits.
                    IconButton.outlined(
                      tooltip: 'Fewer servings',
                      onPressed: _servings > 1
                          ? () => setState(() {
                                _servings--;
                                _servingsTouched = true;
                              })
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text(
                        '$_servings',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'More servings',
                      onPressed: _servings < _maxServings
                          ? () => setState(() {
                                _servings++;
                                _servingsTouched = true;
                              })
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _servings == 1 ? 'serving' : 'servings',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Meal', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search meals...',
                    prefixIcon: Icon(Icons.search),
                  ),
                  // Lowercased once here so the filter below only has to
                  // lowercase the meal names.
                  onChanged: (value) =>
                      setState(() => _mealSearchQuery = value.toLowerCase()),
                ),
              ],
            ),
          ),
          Expanded(
            child: mealsState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Failed to load meals: $error')),
              data: (meals) {
                // Search is done on the device, no extra API call.
                final filtered = _mealSearchQuery.isEmpty
                    ? meals
                    : meals
                        .where((m) => m.name.toLowerCase().contains(_mealSearchQuery))
                        .toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No meals found'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final meal = filtered[index];
                    final isSelected = _selectedMealId == meal.id;
                    return _MealPickerTile(
                      meal: meal,
                      servings: _servings,
                      isSelected: isSelected,
                    onTap: () async {
                        setState(() => _selectedMealId = meal.id);
                        // Auto-suggest servings only for new entries, and
                        // never after the user has set servings themselves.
                        if (widget.isEditing || _servingsTouched) return;
                        try {
                          final n = await ref.read(
                            mealNutritionAdequacyProvider(meal.id).future,
                          );
                          final rec = n.recommendedServings;
                          // The request is async, so re-check that the
                          // screen is still open, this meal is still
                          // selected and the user hasn't touched servings.
                          if (mounted &&
                              rec != null &&
                              _selectedMealId == meal.id &&
                              !_servingsTouched) {
                            setState(() => _servings = rec);
                          }
                        } catch (_) {
                          // Keep the current servings if nutrition can't load.
                        }
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Pinned outside the scroll area so Save is always reachable.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            // Disabled while saving to prevent double submits.
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.isEditing ? 'Save Changes' : 'Add to Plan'),
          ),
        ),
      ),
    );
  }
}

// One selectable meal row in the picker list.
class _MealPickerTile extends StatelessWidget {
  final MealModel meal;
  final int servings;
  final bool isSelected;
  final VoidCallback onTap;

  const _MealPickerTile({
    required this.meal,
    required this.servings,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // The meal's cost is stored for one serving.
    final cost = formatPeso(meal.estimatedCostFor(servings));
    final costLabel = servings == 1 ? cost : '$cost for $servings servings';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      // Highlight the selected meal.
      color: isSelected ? theme.colorScheme.primaryContainer : null,
      child: ListTile(
        onTap: onTap,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          // Falls back to an icon if there is no image or it fails to load.
          child: meal.imageUrl != null
              ? Image.network(
                  meal.imageUrl!,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  // ignore: unnecessary_underscores
                  errorBuilder: (_, __, ___) => const Icon(Icons.restaurant),
                )
              : const Icon(Icons.restaurant),
        ),
        title: Text(meal.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(costLabel),
        trailing: isSelected
            ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
            : null,
      ),
    );
  }
}