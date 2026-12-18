import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

abstract class RecipeSuggestionsRepository {
  Future<String> uploadImage(String filePath);
  Future<RecipeSuggestion> submit({
    required String name,
    String? description,
    required String ingredientsText,
    required String stepsText,
    String? imageUrl,
    String? contributorName,
  });
  Future<List<RecipeSuggestion>> getMine();
}