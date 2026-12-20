import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

// Contract the rest of the app depends on for recipe suggestions. The data
// layer provides the implementation, so nothing here knows about Dio or JSON.
abstract class RecipeSuggestionsRepository {
  // Uploads a photo and returns its URL, to be passed to submit() as imageUrl.
  Future<String> uploadImage(String filePath);
  // Sends a new suggestion for admin review. Only the name, ingredients and
  // steps are required. Throws SuggestionLimitException if the daily limit
  // has been reached.
  Future<RecipeSuggestion> submit({
    required String name,
    String? description,
    required String ingredientsText,
    required String stepsText,
    String? imageUrl,
    String? contributorName,
  });
  // The current user's own suggestions, including their review status.
  Future<List<RecipeSuggestion>> getMine();
}