import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/features/grocery_list/data/grocery_checklist_storage.dart';
import 'package:meal_recommendation_app/features/grocery_list/presentation/providers/grocery_list_provider.dart';
import 'package:meal_recommendation_app/features/grocery_list/presentation/widgets/grocery_list_item_card.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';


class GroceryListScreen extends ConsumerStatefulWidget {
  // Both optional — omit both to let the backend default to the
  // current Monday–Sunday week. When launched from the meal planner,
  // pass the currently-viewed week so the list matches what's on screen.
  final DateTime? startDate;
  final DateTime? endDate;

  const GroceryListScreen({super.key, this.startDate, this.endDate});

  @override
  ConsumerState<GroceryListScreen> createState() => _GroceryListScreenState();
}

class _GroceryListScreenState extends ConsumerState<GroceryListScreen> {
  // Ingredients the user has ticked off. Kept locally and saved to storage
  // so the checks survive closing the app.
  final Set<String> _checkedIngredients = {};

  @override
  void initState() {
    super.initState();
    // Post-frame so the provider is not modified while the widget tree is
    // still building.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(groceryListControllerProvider.notifier).loadGroceryList(
            startDate: widget.startDate,
            endDate: widget.endDate,
          );

      // Restore the saved checks for this week.
      final saved = await GroceryChecklistStorage.load(_effectiveStartDate());
      // The screen may have been closed while loading from storage.
      if (mounted) setState(() => _checkedIngredients.addAll(saved));
    });
  }

  // Mirrors the backend's default: Monday of the current week.
  // Used as the persistence key when no explicit startDate was passed
  // in (i.e. the screen is showing the backend's default "this week").
  DateTime _effectiveStartDate() {
    if (widget.startDate != null) return widget.startDate!;
    final now = DateTime.now();
    // Strip the time so the same week always gives the same key.
    final today = DateTime(now.year, now.month, now.day);
    // weekday: Monday = 1, so this steps back to Monday.
    return today.subtract(Duration(days: today.weekday - 1));
  }

  void _reload() {
    ref.read(groceryListControllerProvider.notifier).loadGroceryList(
          startDate: widget.startDate,
          endDate: widget.endDate,
        );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    // watch (not read) so the screen rebuilds when the list changes.
    final state = ref.watch(groceryListControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Grocery List',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // AsyncValue.when forces us to handle loading, error and data states
      body: state.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.burntOrange),
        ),
        error: (error, _) => _ErrorState(
          message: friendlyErrorMessage(error),
          onRetry: _reload,
        ),
        data: (list) {
          // A null list and an empty list are both "nothing to buy".
          if (list == null || list.items.isEmpty) {
            return const _EmptyState();
          }

          // Count only items that are still in the list, so old checks for
          // removed ingredients don't inflate the number.
          final checkedCount = list.items
              .where((i) => _checkedIngredients.contains(i.ingredient))
              .length;

          return RefreshIndicator(
            color: AppColors.burntOrange,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_formatDate(list.startDate)} – ${_formatDate(list.endDate)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.lightSecondaryText,
                      ),
                    ),
                    Text(
                      '$checkedCount/${list.items.length} checked',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.burntOrange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                // The backend may not return a cost estimate, so only show
                // the total when it exists.
                if (list.displayTotalEstimatedCost != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Estimated total: ${list.displayTotalEstimatedCost}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.burntOrange,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                for (final item in list.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GroceryListItemCard(
                      item: item,
                      isChecked: _checkedIngredients.contains(item.ingredient),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _checkedIngredients.add(item.ingredient);
                          } else {
                            _checkedIngredients.remove(item.ingredient);
                          }
                        });
                        GroceryChecklistStorage.save(
                          _effectiveStartDate(),
                          _checkedIngredients,
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// Shown when there is nothing to buy for the selected week.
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
            const Icon(
              Icons.shopping_cart_outlined,
              size: 64,
              color: AppColors.burntOrange,
            ),
            const SizedBox(height: 16),
            Text('Nothing to buy', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Plan some meals for this week and we\'ll list what you still need.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// Shown when loading fails, with a retry button.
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