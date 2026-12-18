import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/networks/network_providers.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/datasources/recipe_suggestions_remote_datasource.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/repositories/recipe_suggestions_repository_impl.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/repositories/recipe_suggestions_repository.dart';

final recipeSuggestionsRemoteDatasourceProvider =
    Provider<RecipeSuggestionsRemoteDatasource>((ref) {
  return RecipeSuggestionsRemoteDatasourceImpl(dio: ref.watch(dioProvider));
});

final recipeSuggestionsRepositoryProvider = Provider<RecipeSuggestionsRepository>((ref) {
  return RecipeSuggestionsRepositoryImpl(
    datasource: ref.watch(recipeSuggestionsRemoteDatasourceProvider),
  );
});