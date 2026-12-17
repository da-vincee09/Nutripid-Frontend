import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/constants/profile_options.dart';
import 'package:meal_recommendation_app/core/networks/api_constants.dart';
import 'package:meal_recommendation_app/core/networks/network_providers.dart';

// Result of searching for an allergy the user typed.
class AllergySearchResult {
  final List<String> suggestions;

  // How many ingredients used in meals this text would exclude right now.
  final int matchedIngredients;

  const AllergySearchResult({
    required this.suggestions,
    required this.matchedIngredients,
  });

  factory AllergySearchResult.fromJson(Map<String, dynamic> json) {
    return AllergySearchResult(
      suggestions: (json['suggestions'] as List<dynamic>? ?? []).cast<String>(),
      matchedIngredients: (json['matched_ingredients'] as num?)?.toInt() ?? 0,
    );
  }
}

// Quick-pick allergies from the backend. Falls back to the built-in list
// if the request fails, so the form never ends up empty.
final allergyOptionsProvider =
    FutureProvider.autoDispose<List<String>>((ref) async {
  final dio = ref.watch(dioProvider);

  try {
    final response = await dio.get(ApiConstants.allergenOptions);
    final options = (response.data as List<dynamic>).cast<String>();
    return options.isEmpty ? ProfileOptions.foodAllergies : options;
  } catch (_) {
    return ProfileOptions.foodAllergies;
  }
});

typedef AllergySearch = Future<AllergySearchResult?> Function(String query);

// Searches suggestions for the "other allergy" field. Returns null on failure.
final allergySearchProvider = Provider<AllergySearch>((ref) {
  final dio = ref.watch(dioProvider);

  return (String query) async {
    try {
      final response = await dio.get(
        ApiConstants.allergySearch,
        queryParameters: {'search': query},
      );
      return AllergySearchResult.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  };
});

final dislikeOptionsProvider =
    FutureProvider.autoDispose<List<String>>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final response = await dio.get(ApiConstants.dislikeOptions);
    return (response.data as List<dynamic>).cast<String>();
  } catch (_) {
    return ProfileOptions.dislikedIngredients;
  }
});

final dislikeSearchProvider = Provider<AllergySearch>((ref) {
  final dio = ref.watch(dioProvider);
  return (String query) async {
    try {
      final response = await dio.get(
        ApiConstants.dislikeSearch,
        queryParameters: {'search': query},
      );
      return AllergySearchResult.fromJson(
        response.data as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  };
});