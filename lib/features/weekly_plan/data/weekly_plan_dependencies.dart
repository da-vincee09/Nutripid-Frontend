import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/core/networks/network_providers.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/datasources/weekly_plan_remote_datasource.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/repositories/weekly_plan_repository_impl.dart';
import 'package:meal_recommendation_app/features/weekly_plan/domain/repositories/weekly_plan_repository.dart';

// Builds the datasource with the shared Dio client, which is where the
// base URL and auth headers are set up.
final weeklyPlanRemoteDatasourceProvider =
    Provider<WeeklyPlanRemoteDatasource>((ref) {
  return WeeklyPlanRemoteDatasourceImpl(dio: ref.watch(dioProvider));
});

// What the rest of the feature should use. It is typed as the abstract
// repository, so the implementation can be swapped (for example in tests)
// without touching the code that depends on it.
final weeklyPlanRepositoryProvider = Provider<WeeklyPlanRepository>((ref) {
  return WeeklyPlanRepositoryImpl(
    datasource: ref.watch(weeklyPlanRemoteDatasourceProvider),
  );
});