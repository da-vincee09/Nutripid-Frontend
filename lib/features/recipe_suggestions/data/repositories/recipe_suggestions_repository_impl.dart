import 'package:meal_recommendation_app/features/recipe_suggestions/data/datasources/recipe_suggestions_remote_datasource.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/repositories/recipe_suggestions_repository.dart';

// Implements the repository contract from the domain layer by delegating to
// the remote datasource. There is no caching or extra logic here yet.
class RecipeSuggestionsRepositoryImpl implements RecipeSuggestionsRepository {
  final RecipeSuggestionsRemoteDatasource datasource;

  RecipeSuggestionsRepositoryImpl({required this.datasource});

  @override
  Future<String> uploadImage(String filePath) => datasource.uploadImage(filePath);

  @override
  Future<RecipeSuggestion> submit({
    required String name,
    String? description,
    required String ingredientsText,
    required String stepsText,
    String? imageUrl,
    String? contributorName,
  }) {
    // The repository takes named parameters, while the API expects a JSON
    // body with snake_case keys, so the mapping happens here.
    // Optional fields are sent as null when not provided.
    return datasource.submit({
      'name': name,
      'description': description,
      'ingredients_text': ingredientsText,
      'steps_text': stepsText,
      'image_url': imageUrl,
      'contributor_name': contributorName,
    });
  }

  @override
  Future<List<RecipeSuggestion>> getMine() => datasource.getMine();
}