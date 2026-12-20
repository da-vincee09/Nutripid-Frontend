import 'dart:async';
import 'package:flutter/material.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/password_validator.dart';

// Displays a live password checklist that disappears after all rules are met.
class PasswordRequirements extends StatefulWidget {
  const PasswordRequirements({
    super.key,
    required this.password,
    this.collapseDelay = const Duration(milliseconds: 700),
  });

  final String password;

  // How long the fully-ticked checklist stays visible before it disappears.
  final Duration collapseDelay;

  @override
  State<PasswordRequirements> createState() => _PasswordRequirementsState();
}

class _PasswordRequirementsState extends State<PasswordRequirements> {
  Timer? _collapseTimer;
  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    // Starts hidden if the password is already valid (e.g. prefilled field),
    // so the checklist doesn't flash on screen for no reason.
    _collapsed = PasswordValidator.isValid(widget.password);
  }

  @override
  void didUpdateWidget(covariant PasswordRequirements oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Called whenever the parent passes a new password.
    // No setState needed here: build() runs right after this anyway.
    _syncCollapse();
  }

  // Controls when the checklist should appear or collapse.
  void _syncCollapse() {
    // Password became invalid: cancel any pending collapse and bring the
    // checklist back so the user can see what is missing.
    if (!PasswordValidator.isValid(widget.password)) {
      _collapseTimer?.cancel();
      _collapseTimer = null;
      _collapsed = false;
      return;
    }

    // Already collapsed, or a collapse is already scheduled: don't restart
    // the timer on every keystroke.
    if (_collapsed || _collapseTimer != null) return;

    // Short delay so the user sees the final rule turn green before it hides.
    _collapseTimer = Timer(widget.collapseDelay, () {
      _collapseTimer = null;
      // The widget may have been removed while the timer was running.
      if (mounted) setState(() => _collapsed = true);
    });
  }

  @override
  void dispose() {
    // Cancels the timer when the widget is removed.
    _collapseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      // Stack the old and new child so they cross-fade instead of the old one
      // pushing the new one down (the default layout uses a Column-like size).
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [
          ...previousChildren,
          // Null-aware element: requires Dart 3.8+.
          ?currentChild,
        ],
      ),
      // Each child needs a different key, otherwise AnimatedSwitcher
      // won't detect the change and nothing animates.
      child: _collapsed
          ? const SizedBox(
              key: ValueKey('password-checklist-collapsed'),
              width: double.infinity,
            )
          : _Checklist(
              key: const ValueKey('password-checklist'),
              password: widget.password,
            ),
    );
  }
}

// Arranges all password requirements into a wrapping list of chips.
class _Checklist extends StatelessWidget {
  const _Checklist({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Rules come from PasswordValidator so the checklist and the
            // form validation always stay in sync.
            for (final rule in PasswordValidator.rules)
              _RuleChip(label: rule.label, met: rule.isMet(password)),
          ],
        ),
      ),
    );
  }
}

// Displays one password requirement with its current validation status.
class _RuleChip extends StatelessWidget {
  const _RuleChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final idleBackground =
        isDark ? AppColors.darkInputBackground : AppColors.inputBackground;
    final idleForeground =
        isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText;

    final background =
        met ? AppColors.olive.withValues(alpha: 0.16) : idleBackground;
    final foreground = met ? AppColors.olive : idleForeground;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              met ? Icons.check_circle : Icons.circle_outlined,
              // Key changes with `met`, which triggers the icon swap animation.
              key: ValueKey(met),
              size: 14,
              color: foreground,
            ),
          ),
          const SizedBox(width: 5),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              fontSize: 12,
              height: 1.2,
              fontWeight: met ? FontWeight.w600 : FontWeight.w500,
              color: foreground,
            ),
            child: Text(label),
          ),
        ],
      ),
    );
  }
}