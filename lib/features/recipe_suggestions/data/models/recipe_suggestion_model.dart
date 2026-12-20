import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';

// Data-layer version of RecipeSuggestion. It adds the JSON parsing and
// leaves the fields themselves to the entity.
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

  // Builds a model from the API response. The API uses snake_case keys,
  // so each one is mapped to its camelCase field here.
  factory RecipeSuggestionModel.fromJson(Map<String, dynamic> json) {
    return RecipeSuggestionModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      ingredientsText: json['ingredients_text'] as String,
      stepsText: json['steps_text'] as String,
      // The fields below can be null in the response: the photo is optional,
      // the contributor name may be hidden, and the admin note only exists
      // once an admin has reviewed the suggestion.
      imageUrl: json['image_url'] as String?,
      contributorName: json['contributor_name'] as String?,
      status: json['status'] as String,
      adminNote: json['admin_note'] as String?,
      // Sent as an ISO 8601 string and converted to a DateTime.
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}