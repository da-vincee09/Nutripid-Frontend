import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_draft_model.dart';
import 'package:meal_recommendation_app/features/weekly_plan/data/models/weekly_plan_request.dart';

// Contract the rest of the app depends on for weekly meal plans. The data
// layer provides the implementation, so nothing here knows about Dio or JSON.
abstract class WeeklyPlanRepository {
  // Asks the server to build a draft plan. Nothing is saved yet, so the user
  // can review it first.
  Future<WeeklyPlanDraftModel> generate(WeeklyPlanGenerateRequest request);
  // Saves a draft the user has approved as their actual plan.
  Future<WeeklyPlanAcceptResult> accept(WeeklyPlanAcceptRequest request);
}