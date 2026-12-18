import 'package:meal_recommendation_app/features/recipe_suggestions/data/datasources/recipe_suggestions_remote_datasource.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/repositories/recipe_suggestions_repository.dart';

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