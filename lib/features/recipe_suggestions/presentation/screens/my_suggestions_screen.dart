import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/app/routes.dart';
import 'package:meal_recommendation_app/core/errors/error_message.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/providers/recipe_suggestions_provider.dart';

// Lists the suggestions the current user has sent in, with the review status
// of each. It only reads state, so it is a ConsumerWidget.
class MySuggestionsScreen extends ConsumerWidget {
  const MySuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mySuggestionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Suggestions',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // Opens the form for sending a new suggestion.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.suggestRecipe),
        backgroundColor: AppColors.burntOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Suggest',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // One branch per state of the provider: loading, failed, or loaded.
      body: state.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.burntOrange),
        ),
        error: (e, _) => _ErrorState(
          message: friendlyErrorMessage(e),
          // invalidate() makes the provider fetch again.
          onRetry: () => ref.invalidate(mySuggestionsProvider),
        ),
        data: (items) {
          if (items.isEmpty) return const _EmptyState();

          // Pull down to reload. Returning the future keeps the spinner
          // visible until the new data arrives.
          return RefreshIndicator(
            color: AppColors.burntOrange,
            onRefresh: () async => ref.refresh(mySuggestionsProvider.future),
            child: ListView.separated(
              // The large bottom padding keeps the last card from being
              // hidden behind the floating button.
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: items.length,
              // ignore: unnecessary_underscores
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) => _SuggestionCard(item: items[i]),
            ),
          );
        },
      ),
    );
  }
}

// One suggestion in the list: name, status badge, and the admin's note if
// there is one.
class _SuggestionCard extends StatelessWidget {
  final RecipeSuggestion item;

  const _SuggestionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    final status = _statusStyle(item.status, secondary);
    // An empty or whitespace-only note is treated as no note.
    final note = item.adminNote?.trim();
    final hasNote = note != null && note.isNotEmpty;

    // The shadow sits on an outer Container because the Material below clips
    // its content, which would cut the shadow off.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Same look as the meal image placeholder.
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.burntOrange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_outlined,
                      size: 26,
                      color: AppColors.burntOrange,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Name on top, status badge below.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _StatusBadge(style: status),
                      ],
                    ),
                  ),
                ],
              ),
              // The note section only appears once the admin has left one.
              if (hasNote) ...[
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: theme.dividerColor.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 10),
                // Bold grey label followed by the note in the normal color.
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Note from the team: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: secondary,
                        ),
                      ),
                      TextSpan(text: note),
                    ],
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkText : AppColors.lightText,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Label, color and icon for one status, bundled so the badge gets them
// together.
typedef _StatusStyle = ({String label, Color color, IconData icon});

// Maps the status string from the API to how it should look. Anything that
// is not approved or rejected is shown as pending.
_StatusStyle _statusStyle(String status, Color neutral) {
  return switch (status) {
    'approved' => (
        label: 'Added to Nutripid!',
        color: AppColors.olive,
        icon: Icons.check_circle_outline_rounded,
      ),
    'rejected' => (
        label: 'Not added',
        color: AppColors.error,
        icon: Icons.highlight_off_rounded,
      ),
    _ => (
        label: 'Pending review',
        color: AppColors.burntOrange,
        icon: Icons.schedule_rounded,
      ),
  };
}

// Same style as the "Nutritionally balanced" badge on the recommendation card.
class _StatusBadge extends StatelessWidget {
  final _StatusStyle style;

  const _StatusBadge({required this.style});

  @override
  Widget build(BuildContext context) {
    // Tinted background and border built from the status color, so each
    // status gets a matching badge.
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: style.color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 12, color: style.color),
          const SizedBox(width: 4),
          Text(
            style.label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: style.color,
            ),
          ),
        ],
      ),
    );
  }
}

// Shown when the user has not sent any suggestions yet.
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
              Icons.lightbulb_outline,
              size: 64,
              color: AppColors.burntOrange,
            ),
            const SizedBox(height: 16),
            Text('No suggestions yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Know a dish that belongs on Nutripid?\n'
              'Tap "Suggest" to share it with our team.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

// Shown when loading the list fails. Takes the message and the retry action
// from the screen, so it has no logic of its own.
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