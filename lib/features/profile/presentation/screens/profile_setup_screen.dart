import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/app/routes.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/features/profile/data/models/profile_create_request.dart';
import 'package:meal_recommendation_app/features/profile/data/models/profile_model.dart';
import 'package:meal_recommendation_app/features/profile/presentation/providers/profile_provider.dart';
import 'package:meal_recommendation_app/features/profile/presentation/widgets/profile_form.dart';

// First-time profile setup. Shown once after sign-up, before the user can
// reach Home. It has no state of its own, so it is a ConsumerWidget.
class ProfileSetupScreen extends ConsumerWidget {
  const ProfileSetupScreen({super.key});

  Future<void> _handleSubmit(
    BuildContext context,
    WidgetRef ref,
    ProfileFormData data,
  ) async {
    // Maps the form's data onto the request the API expects.
    final request = ProfileCreateRequest(
      firstName: data.firstName,
      lastName: data.lastName,
      dateOfBirth: data.dateOfBirth,
      sex: data.sex,
      budgetPerMeal: data.budgetPerMeal,
      cookingSkillLevel: data.cookingSkillLevel,
      physicalActivityLevel: data.physicalActivityLevel,
      foodAllergies: data.foodAllergies,
      dislikedIngredients: data.dislikedIngredients,
    );

    // The screen may have been closed while the request was running.
    final success = await ref.read(profileControllerProvider.notifier).createProfile(request);

    if (!context.mounted) return;

    if (success) {
      // The photo is uploaded separately, and only after the profile
      // has been created.
      if (data.profileImageFile != null) {
        final imageSuccess = await ref
            .read(profileControllerProvider.notifier)
            .uploadProfileImage(data.profileImageFile!);

        // A failed photo upload doesn't undo the profile. The user is
        // told, and can add the photo later from the profile screen.
        if (!imageSuccess && context.mounted) {
          context.showSnackBar(
            'Profile created, but the photo failed to upload. '
            'You can add it later from your profile.',
            isError: true,
          );
        }
      }

      if (context.mounted) {
        context.showSnackBar('Profile created!');
        // go() replaces the stack instead of pushing, so the back button
        // can't return to the setup screen.
        context.go(AppRoutes.home);
      }
    }
    // Failure of createProfile() itself is surfaced by the ref.listen
    // error handler already in build().
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Shows an error snackbar whenever the profile state turns into an
    // error. This covers a failed create, since _handleSubmit doesn't
    // show its own message for that.
    ref.listen<AsyncValue<ProfileModel?>>(profileControllerProvider, (previous, next) {
      next.whenOrNull(
        error: (error, _) {
          context.showSnackBar(
            'Could not create profile. Please try again.',
            isError: true,
          );
        },
      );
    });

    // Passed to the form so it can disable submit while a request is running.
    final isLoading = ref.watch(profileControllerProvider).isLoading;

    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      // No AppBar and no back button: setup is required before using the app.
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Complete Your Profile',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tell us a bit about yourself so we can personalize your '
                'meal recommendations.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkSecondaryText
                          : AppColors.lightSecondaryText,
                    ),
              ),
              const SizedBox(height: 24),
              // The same form is used on the edit profile screen. Here it
              // starts empty, since there is no initialProfile.
              ProfileForm(
                submitLabel: 'Finish Setup',
                isLoading: isLoading,
                onSubmit: (data) => _handleSubmit(context, ref, data),
              ),
            ],
          ),
        ),
      ),
    );
  }
}