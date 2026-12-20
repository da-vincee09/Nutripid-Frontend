import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/constants/profile_options.dart';
import 'package:meal_recommendation_app/core/networks/api_constants.dart';
import 'package:meal_recommendation_app/core/networks/network_providers.dart';

// Result of searching for an allergy the user typed.
// The dislike search reuses this same shape.
class AllergySearchResult {
  final List<String> suggestions;

  // How many ingredients used in meals this text would exclude right now.
  final int matchedIngredients;

  const AllergySearchResult({
    required this.suggestions,
    required this.matchedIngredients,
  });

  // Missing values fall back to an empty list and 0, so a partial response
  // from the backend doesn't crash the form.
  factory AllergySearchResult.fromJson(Map<String, dynamic> json) {
    return AllergySearchResult(
      suggestions: (json['suggestions'] as List<dynamic>? ?? []).cast<String>(),
      matchedIngredients: (json['matched_ingredients'] as num?)?.toInt() ?? 0,
    );
  }
}

// Quick-pick allergies from the backend. Falls back to the built-in list
// if the request fails, so the form never ends up empty.
// autoDispose drops the cached list when no screen is using it, so it is
// fetched fresh the next time the form opens.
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

// A search function: takes what the user typed, returns suggestions, or
// null if the request failed. Used for both allergy and dislike search.
typedef AllergySearch = Future<AllergySearchResult?> Function(String query);

// Searches suggestions for the "other allergy" field. Returns null on failure.
// The provider hands out a function, so the widget can call it on each
// keystroke (after its own debounce).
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

// Quick-pick disliked ingredients from the backend. Falls back to the
// built-in list if the request fails.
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

// Same as allergySearchProvider, but for the "other disliked ingredient"
// field. Returns null on failure.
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