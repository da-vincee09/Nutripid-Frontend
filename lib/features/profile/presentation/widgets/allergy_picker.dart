import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/constants/profile_options.dart';
import 'package:meal_recommendation_app/features/profile/data/allergy_dependencies.dart';

// Quick-pick chips from the server, plus a free-text field so users can add
// anything that is not listed. Used for allergies and disliked ingredients.
class AllergyPicker extends ConsumerStatefulWidget {
  // The parent form owns the selection. This widget only reports changes.
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final InputDecoration inputDecoration;

  // false = food allergies, true = disliked ingredients.
  final bool forDislikes;

  const AllergyPicker({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.inputDecoration,
    this.forDislikes = false,
  });

  @override
  ConsumerState<AllergyPicker> createState() => _AllergyPickerState();
}

class _AllergyPickerState extends ConsumerState<AllergyPicker> {
  final TextEditingController _controller = TextEditingController();
  // Delays the server search until the user pauses typing.
  Timer? _debounce;
  // Latest search result, or null when there is nothing to show.
  AllergySearchResult? _result;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // Comparisons ignore case, so "Peanut" and "peanut" count as the same entry.
  bool _isSelected(String value) {
    final lower = value.toLowerCase();
    return widget.selected.any((s) => s.toLowerCase() == lower);
  }

  void _remove(String value) {
    final lower = value.toLowerCase();
    widget.onChanged(
      widget.selected.where((s) => s.toLowerCase() != lower).toSet(),
    );
  }

  void _toggle(String value) {
    if (_isSelected(value)) {
      _remove(value);
    } else {
      widget.onChanged({...widget.selected, value});
    }
  }

  // Adds a typed or suggested value, then resets the input and suggestions.
  void _addTyped(String raw) {
    // Trims and collapses repeated spaces before saving.
    final value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (value.isEmpty) return;

    if (!_isSelected(value)) {
      widget.onChanged({...widget.selected, value});
    }

    _debounce?.cancel();
    _controller.clear();
    setState(() => _result = null);
  }

  // Searches the server 300 ms after the user stops typing.
  void _onTextChanged(String text) {
    _debounce?.cancel();
    final query = text.trim();

    if (query.isEmpty) {
      setState(() => _result = null);
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 300), () async {
      final search = ref.read(
        widget.forDislikes ? dislikeSearchProvider : allergySearchProvider,
      );
      final result = await search(query);
      // Drops the result if the screen closed or the user kept typing
      // while the request was running.
      if (!mounted || _controller.text.trim() != query) return;
      setState(() => _result = result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Uses the built-in list until the server options load, or if they fail.
    final fallback = widget.forDislikes
        ? ProfileOptions.dislikedIngredients
        : ProfileOptions.foodAllergies;
   
    final options = ref
        .watch(widget.forDislikes
            ? dislikeOptionsProvider
            : allergyOptionsProvider)
        .maybeWhen(data: (data) => data, orElse: () => fallback);
    
    final optionKeys = options.map((o) => o.toLowerCase()).toSet();

    // Selected entries that are not in the quick-pick list.
    final custom = widget.selected
        .where((s) => !optionKeys.contains(s.toLowerCase()))
        .toList()
      ..sort();
    
    // Hides suggestions the user has already picked.
    final result = _result;
    
    final suggestions = (result?.suggestions ?? const <String>[])
        .where((s) => !_isSelected(s))
        .toList();
    
    // True when the search found nothing at all, meaning no meal in the
    // app contains this ingredient.
    final showNoMatchHint = result != null &&
        result.suggestions.isEmpty &&
        result.matchedIngredients == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Quick-pick chips first, then the user's own entries as removable chips.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              FilterChip(
                label: Text(option),
                selected: _isSelected(option),
                onSelected: (_) => _toggle(option),
                selectedColor: AppColors.olive.withValues(alpha: 0.85),
                labelStyle: TextStyle(
                  color: _isSelected(option) ? Colors.white : null,
                  fontWeight:
                      _isSelected(option) ? FontWeight.w600 : FontWeight.w400,
                ),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: _isSelected(option)
                        ? AppColors.olive
                        : Colors.transparent,
                  ),
                ),
              ),
            for (final value in custom)
              InputChip(
                label: Text(value),
                selected: true,
                showCheckmark: false,
                selectedColor: AppColors.olive.withValues(alpha: 0.85),
                labelStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                deleteIconColor: Colors.white,
                onDeleted: () => _remove(value),
                shape: const StadiumBorder(
                  side: BorderSide(color: AppColors.olive),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        // Free-text entry. Enter or the + button adds the value.
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          onChanged: _onTextChanged,
          onSubmitted: _addTyped,
          decoration: widget.inputDecoration.copyWith(
            suffixIcon: IconButton(
              icon: const Icon(
                Icons.add_circle,
                color: AppColors.burntOrange,
              ),
              onPressed: () => _addTyped(_controller.text),
            ),
          ),
        ),
        // Server suggestions for what the user is typing. Tapping one adds it.
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final suggestion in suggestions)
                ActionChip(
                  label: Text(suggestion),
                  onPressed: () => _addTyped(suggestion),
                ),
            ],
          ),
        ],
        // The entry can still be saved, it just won't filter any meals yet.
        if (showNoMatchHint)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.burntOrange
                  .withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'No meals in the app contain this yet, so nothing is filtered '
              'for now. We will still keep it on your profile.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
      ],
    );
  }
}