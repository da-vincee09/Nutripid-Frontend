import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:meal_recommendation_app/features/meals/presentation/providers/meal_provider.dart';
import 'package:meal_recommendation_app/features/meals/presentation/widgets/meal_card.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';

class MealsScreen extends ConsumerStatefulWidget {
  const MealsScreen({super.key});

  @override
  ConsumerState<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends ConsumerState<MealsScreen> {
  @override
  void initState() {
    super.initState();
    // Post-frame so the providers are not modified while the widget tree
    // is still building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mealControllerProvider.notifier).loadMeals();
      // Favorites are loaded too so each meal card can show whether it
      // is already saved.
      ref.read(favoritesControllerProvider.notifier).loadFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    // state tracks loading/error of the fetch. filteredMeals is the list
    // after the search query is applied.
    final state = ref.watch(mealControllerProvider);
    final filteredMeals = ref.watch(filteredMealsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
            'Meals',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search meals or ingredients...',
                prefixIcon: Icon(Icons.search),
              ),
              // The query lives in a provider, and filteredMealsProvider
              // reacts to it, so filtering happens on the device without
              // another API call.
              onChanged: (value) =>
                  ref.read(mealSearchQueryProvider.notifier).state = value,
            ),
          ),
          Expanded(
            child: state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => _ErrorState(
                message: friendlyErrorMessage(error),
                onRetry: () =>
                    ref.read(mealControllerProvider.notifier).loadMeals(),
              ),
              // The list comes from filteredMeals, not from `data`, so the
              // data value itself is not used here.
              data: (_) {
                if (filteredMeals.isEmpty) {
                  return const _EmptyState();
                }

                return RefreshIndicator(
                  // Returning the Future keeps the spinner visible until
                  // the reload finishes.
                  onRefresh: () =>
                      ref.read(mealControllerProvider.notifier).loadMeals(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: filteredMeals.length,
                    // ignore: unnecessary_underscores
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final meal = filteredMeals[index];
                      return MealCard(
                        meal: meal,
                        // push (not go) so the back button returns here.
                        onTap: () => context.push('/meals/${meal.id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// Shown when no meal matches the search, or there are no meals at all.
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
              Icons.restaurant_menu_outlined,
              size: 64,
              color: theme.colorScheme.secondary,
            ),
            const SizedBox(height: 16),
            Text('No meals found', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Try a different search, or check back once more meals are added.',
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