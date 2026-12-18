class RecipeSuggestion {
  final String id;
  final String name;
  final String? description;
  final String ingredientsText;
  final String stepsText;
  final String? imageUrl;
  final String? contributorName;
  final String status; // pending | approved | rejected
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
class SuggestionLimitException implements Exception {
  const SuggestionLimitException();
}