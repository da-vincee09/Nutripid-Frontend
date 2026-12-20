import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/features/profile/presentation/providers/profile_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/app/routes.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    // Post-frame so the first build completes before we possibly
    // navigate away — avoids "navigation during build" issues.
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveDestination());
  }

  // Decides where the app starts: Login, Profile Setup or Home.
  // Also used by the "Try again" button, so it clears any old error first.
  Future<void> _resolveDestination() async {
    setState(() => _error = null);

    // A brief, deliberate pause so the splash branding is actually seen,
    // even on a fast/cached session check. Not required for correctness.
    await Future.delayed(const Duration(milliseconds: 600));

    // Read from the locally stored session, so this check needs no network.
    final session = Supabase.instance.client.auth.currentSession;

    // The screen may have been closed during the delay.
    if (!mounted) return;

    if (session == null) {
      context.go(AppRoutes.login);
      return;
    }

    // Session exists — figure out whether this user has a profile yet.
    await ref.read(profileControllerProvider.notifier).loadProfile();

    if (!mounted) return;

    final profileState = ref.read(profileControllerProvider);

    profileState.when(
      data: (profile) {
        // No profile yet means the user never finished setup.
        if (profile == null) {
          context.go(AppRoutes.profileSetup);
        } else {
          context.go(AppRoutes.home);
        }
      },
      loading: () {
        // Shouldn't happen — we awaited loadProfile() above — but guard
        // anyway rather than leaving the user stuck on a blank splash.
        setState(() => _error = 'This is taking longer than expected.');
      },
      error: (error, _) {
        // Stay on the splash with a retry button instead of logging the
        // user out, since the session itself is still valid.
        setState(() => _error = 'Couldn\'t connect. Check your internet '
            'connection and try again.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            // Increase the top value (120) to push the logo lower,
            // decrease it to move it back up.
            padding: const EdgeInsets.fromLTRB(32, 120, 32, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.restaurant_menu_rounded,
                    size: 52,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Nutripid',
                  style: textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Affordable meals. Smarter choices.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 40),

                // Reserved minimum height so the logo stays put when the
                // spinner is swapped for the error message.
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 120),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      // Different keys so AnimatedSwitcher can tell the
                      // spinner and the error apart and animate between them.
                      child: _error == null
                          ? const SizedBox(
                              key: ValueKey('loading'),
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.orange,
                              ),
                            )
                          : Column(
                              key: const ValueKey('error'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton(
                                  // Re-runs the whole check from the start.
                                  onPressed: _resolveDestination,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.orange,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                      vertical: 12,
                                    ),
                                  ),
                                  child: const Text('Try again'),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}