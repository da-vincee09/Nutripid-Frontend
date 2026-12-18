import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/recipe_suggestions_dependencies.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

// The signed-in user's own suggestions, with their review status.
final mySuggestionsProvider = FutureProvider.autoDispose<List<RecipeSuggestion>>((ref) {
  return ref.watch(recipeSuggestionsRepositoryProvider).getMine();
});