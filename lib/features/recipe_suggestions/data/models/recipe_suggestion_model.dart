import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

class RecipeSuggestionModel extends RecipeSuggestion {
  const RecipeSuggestionModel({
    required super.id,
    required super.name,
    super.description,
    required super.ingredientsText,
    required super.stepsText,
    super.imageUrl,
    super.contributorName,
    required super.status,
    super.adminNote,
    required super.createdAt,
  });

  factory RecipeSuggestionModel.fromJson(Map<String, dynamic> json) {
    return RecipeSuggestionModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      ingredientsText: json['ingredients_text'] as String,
      stepsText: json['steps_text'] as String,
      imageUrl: json['image_url'] as String?,
      contributorName: json['contributor_name'] as String?,
      status: json['status'] as String,
      adminNote: json['admin_note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}