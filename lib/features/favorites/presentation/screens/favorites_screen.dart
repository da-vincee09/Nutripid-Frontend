import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/routes.dart';
import 'package:meal_recommendation_app/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:meal_recommendation_app/features/favorites/presentation/widgets/favorite_meal_card.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    // Post-frame so the provider is not modified while the widget tree is
    // still building. This fetches fresh favorites every time the screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(favoritesControllerProvider.notifier).loadFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    // watch (not read) so the screen rebuilds when the favorites change.
    final state = ref.watch(favoritesControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Favorites', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      // AsyncValue.when forces us to handle loading, error and data states.
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Failed to load favorites: $error')),
        data: (favorites) {
          if (favorites.isEmpty) {
            return const _EmptyState();
          }

          return RefreshIndicator(
            // Pull-to-refresh reuses the same load method as initState.
            onRefresh: () => ref.read(favoritesControllerProvider.notifier).loadFavorites(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: favorites.length,
              // ignore: unnecessary_underscores
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final favorite = favorites[index];
                return FavoriteMealCard(
                  favorite: favorite,
                  // push (not go) so the back button returns to Favorites.
                  onTap: () => context.push(AppRoutes.mealDetail(favorite.meal.id)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// Shown when the user has no saved meals yet.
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
            Icon(Icons.favorite_border, size: 64, color: theme.colorScheme.secondary),
            const SizedBox(height: 16),
            Text('No favorites yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Tap the heart on a meal to save it here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}