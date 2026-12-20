// Domain entity for a recipe suggestion a user sends in for admin review.
// It has no JSON logic, since parsing lives in RecipeSuggestionModel.
class RecipeSuggestion {
  final String id;
  final String name;
  final String? description;
  // The ingredients and steps are stored as plain text, not structured lists.
  final String ingredientsText;
  final String stepsText;
  final String? imageUrl;
  final String? contributorName;
  final String status; // pending | approved | rejected
  // Set by the admin when reviewing, so it is null while still pending.
  final String? adminNote;
  final DateTime createdAt;

  const RecipeSuggestion({
    required this.id,
    required this.name,
    this.description,
    required this.ingredientsText,
    required this.stepsText,
    this.imageUrl,
    this.contributorName,
    required this.status,
    this.adminNote,
    required this.createdAt,
  });
}

// Thrown when the user has reached the daily suggestion limit.
// The datasource throws it when the server answers with a 429.
class SuggestionLimitException implements Exception {
  const SuggestionLimitException();
}