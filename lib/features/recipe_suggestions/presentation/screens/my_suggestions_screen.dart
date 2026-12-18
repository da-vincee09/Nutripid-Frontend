import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/routes.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/providers/recipe_suggestions_provider.dart';

class MySuggestionsScreen extends ConsumerWidget {
  const MySuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mySuggestionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Suggestions', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.suggestRecipe),
        icon: const Icon(Icons.add),
        label: const Text('Suggest'),
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load suggestions: $e')),
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'You have not suggested a recipe yet.\nTap "Suggest" to share one!',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(mySuggestionsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              // ignore: unnecessary_underscores
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _SuggestionCard(item: items[i]),
            ),
          );
        },
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final RecipeSuggestion item;

  const _SuggestionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (item.status) {
      'approved' => ('Added to Nutripid!', Colors.green),
      'rejected' => ('Not added', Colors.red),
      _ => ('Pending review', Colors.orange),
    };

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 6),
            Chip(
              label: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              backgroundColor: color.withValues(alpha: 0.12),
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
            ),
            if (item.adminNote != null && item.adminNote!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Note from the team: ${item.adminNote}'),
            ],
          ],
        ),
      ),
    );
  }
}