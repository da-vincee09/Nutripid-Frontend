import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/main_shell.dart';
import 'package:meal_recommendation_app/app/page_transitions.dart';
import 'package:meal_recommendation_app/features/authentication/presentation/screens/login_screen.dart';
import 'package:meal_recommendation_app/features/authentication/presentation/screens/register_screen.dart';
import 'package:meal_recommendation_app/features/authentication/presentation/screens/reset_password_screen.dart';
import 'package:meal_recommendation_app/features/authentication/presentation/screens/splash_screen.dart';
import 'package:meal_recommendation_app/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:meal_recommendation_app/features/grocery_list/presentation/screens/grocery_list_screen.dart';
import 'package:meal_recommendation_app/features/home/presentation/screens/home_screen.dart';
import 'package:meal_recommendation_app/features/meal_planner/data/models/meal_plan_entry_model.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/screens/add_edit_meal_plan_entry_screen.dart';
import 'package:meal_recommendation_app/features/meals/presentation/screens/meal_detail_screen.dart';
import 'package:meal_recommendation_app/features/meals/presentation/screens/meals_screen.dart';
import 'package:meal_recommendation_app/features/pantry/presentation/screens/pantry_screen.dart';
import 'package:meal_recommendation_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:meal_recommendation_app/features/profile/presentation/screens/profile_setup_screen.dart';
import 'package:meal_recommendation_app/features/recommendations/presentation/screens/recommendations_screen.dart';
import 'package:meal_recommendation_app/features/meal_planner/presentation/screens/meal_planner_screen.dart';
import 'package:meal_recommendation_app/features/settings/presentation/screens/settings_screen.dart';
import 'package:meal_recommendation_app/features/weekly_plan/presentation/screens/weekly_plan_draft_screen.dart';
import 'package:meal_recommendation_app/features/savings/presentation/screens/savings_screen.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/screens/suggest_recipe_screen.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/screens/my_suggestions_screen.dart';
import 'routes.dart';

// Central configuration for all application navigation.
final appRouter = GoRouter(
  // Sets the splash screen as the first screen when the app opens.
  initialLocation: AppRoutes.splash,

  // Defines all available routes and their corresponding screens.
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: 'splash',
      // Uses a fade transition when displaying the splash screen.
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        type: TransitionType.fade,
        child: const SplashScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const LoginScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.register,
      name: 'register',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const RegisterScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.resetPassword,
      name: 'resetPassword',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const ResetPasswordScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.profileSetup,
      name: 'profileSetup',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const ProfileSetupScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.profile,
      name: 'profile',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const ProfileScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.groceryList,
      name: 'groceryList',
      builder: (context, state) {
        // Retrieves optional date information passed to the grocery list screen.
        final extra = state.extra as Map<String, dynamic>?;
        return GroceryListScreen(
          startDate: extra?['startDate'] as DateTime?,
          endDate: extra?['endDate'] as DateTime?,
        );
      },
    ),

    GoRoute(
      path: AppRoutes.favorites,
      name: 'favorites',
      builder: (context, state) => const FavoritesScreen(),
    ),

    GoRoute(
      path: '/meal-detail/:id',
      name: 'mealDetailStandalone',
      builder: (context, state) {
        // Gets the meal ID from the URL to display the correct meal details.
        final mealId = state.pathParameters['id']!;
        return MealDetailScreen(mealId: mealId);
      },
    ),

    GoRoute(
      path: AppRoutes.settings,
      name: 'settings',
      pageBuilder: (context, state) => buildPageWithTransition(
        context: context,
        state: state,
        child: const SettingsScreen(),
      ),
    ),

    GoRoute(
      path: AppRoutes.weeklyPlanner,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return WeeklyPlanDraftScreen(weekStart: extra['weekStart'] as DateTime);
      },
    ),

    GoRoute(
      path: AppRoutes.savings,
      name: 'savings',
      builder: (context, state) => const SavingsScreen(),
    ),

    GoRoute(
      path: AppRoutes.suggestRecipe,
      name: 'suggestRecipe',
      builder: (context, state) => const SuggestRecipeScreen(),
    ),
    
    GoRoute(
      path: AppRoutes.mySuggestions,
      name: 'mySuggestions',
      builder: (context, state) => const MySuggestionsScreen(),
    ),

    // Defines the five bottom navigation branches and their shared layout.
    StatefulShellRoute.indexedStack(
      // Wraps the selected navigation branch inside the MainShell layout.
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),

      // Each branch represents a main tab and maintains its own navigation state.
      branches: [
        // Home navigation branch.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              name: 'home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),

        // Meals branch, including its nested meal details screen.
        StatefulShellBranch(
          routes: [
           GoRoute(
              path: '/meals',
              builder: (context, state) => const MealsScreen(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (context, state) {
                    // Gets the selected meal ID from the URL.
                    final mealId = state.pathParameters['id']!;
                    return MealDetailScreen(mealId: mealId);
                  },
                ),
              ],
            ),
          ],
        ),

        // Meal planner branch, including the add or edit meal plan screen.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.mealPlanner,
              name: 'mealPlanner',
              builder: (context, state) => const MealPlannerScreen(),
              routes: [
                GoRoute(
                  path: 'add',
                  builder: (context, state) {
                    // Retrives optional data for creating or editing a meal plan.
                    final extra = state.extra as Map<String, dynamic>?;
                    return AddEditMealPlanEntryScreen(
                      initialDate: extra?['date'] as DateTime?,
                      existingEntry: extra?['entry'] as MealPlanEntryModel?,
                    );
                  },
                ),
              ],
            ),
          ],
        ),

        // For You branch for personalized meal recommendations.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.recommendations,
              name: 'recommendations',
              builder: (context, state) => const RecommendationsScreen(),
            ),
          ],
        ),

        // Pantry branch for managing available ingredients. 
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.pantry,
              name: 'pantry',
              builder: (context, state) => const PantryScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);