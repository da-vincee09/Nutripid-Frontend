import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/app/routes.dart';
import 'package:meal_recommendation_app/core/providers/theme_mode_provider.dart';
import 'package:meal_recommendation_app/core/widgets/confirm_dialog.dart';
import 'package:meal_recommendation_app/features/authentication/presentation/providers/auth_provider.dart';

// App settings: theme, community links, and account actions. It only reads
// providers and keeps no local state, so it is a ConsumerWidget.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  // Asks first, then signs out and sends the user to the login screen.
  Future<void> _confirmAndSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Sign out?',
      message: "You'll need to sign back in to access your account.",
      confirmLabel: 'Sign Out',
    );

    // Dismissing the dialog may return null, which also counts as "no".
    if (confirmed != true) return;

    await ref.read(authControllerProvider.notifier).signOut();

    // The screen may have been closed while signing out.
    if (context.mounted) {
      // go() replaces the stack, so the back button can't return to the app.
      context.go(AppRoutes.login);
    }
  }

  // Simple info dialog with a short description and the contact email.
  // The email is selectable so users can copy it.
  void _showAbout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'About Nutripid',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A budget-friendly meal recommendation app for students.',
              textAlign: TextAlign.left,
            ),
            const SizedBox(height: 12),
            const Text('Questions or recipe ideas?'),
            const SizedBox(height: 4),
            SelectableText(
              'nutripid.org@gmail.com',
              style: TextStyle(
                color: AppColors.burntOrange,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            // Uses dialogContext so only the dialog is closed, not the screen.
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeControllerProvider);
    // Watched so the Sign Out row can show a spinner and disable itself
    // while the request is running.
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionLabel('Appearance'),
          const SizedBox(height: 8),
          // Theme picker. The selection comes from the provider, so the
          // choice is applied app-wide as soon as it changes.
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode_outlined),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.settings_suggest_outlined),
                  ),
                ],
                selected: {themeMode},
                onSelectionChanged: (selection) {
                  ref
                      .read(themeModeControllerProvider.notifier)
                      .setThemeMode(selection.first);
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel('Community'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lightbulb_outline),
                  title: const Text('Suggest a Recipe'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.suggestRecipe),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.history),
                  title: const Text('My Suggestions'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.mySuggestions),
                ),
                const Divider(height: 1),
                // Opens a dialog instead of a new screen.
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About Nutripid'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showAbout(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel('Account'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                // Opens the profile screen, which has the edit mode.
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Edit Profile'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(AppRoutes.profile),
                ),
                const Divider(height: 1),
                // Red to mark it as a destructive action. While signing out,
                // a spinner replaces the arrow and taps are ignored so the
                // request can't be sent twice.
                ListTile(
                  leading: Icon(Icons.logout, color: theme.colorScheme.error),
                  title: Text('Sign Out', style: TextStyle(color: theme.colorScheme.error)),
                  trailing: authState.isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: authState.isLoading
                      ? null
                      : () => _confirmAndSignOut(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Small orange heading above each group of settings.
class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Small left padding lines the text up with the card's content.
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppColors.burntOrange,
        ),
      ),
    );
  }
}