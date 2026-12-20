import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/networks/network_providers.dart';
import 'package:meal_recommendation_app/features/savings/data/datasources/savings_remote_datasource.dart';
import 'package:meal_recommendation_app/features/savings/data/repositories/savings_repository_impl.dart';
import 'package:meal_recommendation_app/features/savings/domain/repositories/savings_repository.dart';

// Builds the datasource with the shared Dio client, which is where the
// base URL and auth headers are set up.
final savingsRemoteDatasourceProvider =
    Provider<SavingsRemoteDatasource>((ref) {
  return SavingsRemoteDatasourceImpl(dio: ref.watch(dioProvider));
});

// What the rest of the feature should use. It is typed as the abstract
// repository, so the implementation can be swapped (for example in tests)
// without touching the code that depends on it.
final savingsRepositoryProvider = Provider<SavingsRepository>((ref) {
  return SavingsRepositoryImpl(
    datasource: ref.watch(savingsRemoteDatasourceProvider),
  );
});