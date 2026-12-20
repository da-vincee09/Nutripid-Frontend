import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/recipe_suggestions_dependencies.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/providers/recipe_suggestions_provider.dart';

const _units = ['g', 'kg', 'ml', 'l', 'pcs', 'tbsp', 'tsp', 'cup', 'cloves'];
// Caps on how many rows the user can add.
const _maxIngredients = 20;
const _maxSteps = 15;

// Spacing and shape used across the screen.
const _fieldGap = 16.0;
const _sectionGap = 28.0;
const _fieldRadius = 12.0;

// Letters (any language), numbers, spaces and a few safe punctuation marks.
final _nameAllowed = RegExp(r"[\p{L}\p{N} \-\(\)'.,]", unicode: true);
final _noNewlines = RegExp(r'[\r\n]');

// One editable ingredient row. It owns its controllers, so they must be
// disposed when the row is removed or the screen closes.
class _IngredientRow {
  // A stable key keeps each row's state attached to it when rows are removed.
  final Key key = UniqueKey();
  final name = TextEditingController();
  final qty = TextEditingController();
  String? unit;

  void dispose() {
    name.dispose();
    qty.dispose();
  }
}

// One editable step.
class _StepRow {
  final Key key = UniqueKey();
  final text = TextEditingController();

  void dispose() => text.dispose();
}

// Form for sending a new recipe suggestion. The ingredients and steps are
// entered as separate rows, then combined into plain text on submit.
class SuggestRecipeScreen extends ConsumerStatefulWidget {
  const SuggestRecipeScreen({super.key});

  @override
  ConsumerState<SuggestRecipeScreen> createState() => _SuggestRecipeScreenState();
}

class _SuggestRecipeScreenState extends ConsumerState<SuggestRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _credit = TextEditingController();

  // Start with one empty row each so the form never looks blank.
  final List<_IngredientRow> _ingredients = [_IngredientRow()];
  final List<_StepRow> _steps = [_StepRow()];

  XFile? _photo;
  // Whether the user wants their name shown if the recipe is added.
  bool _showName = true;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _credit.dispose();
    for (final i in _ingredients) {
      i.dispose();
    }
    for (final s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    // Resized and compressed before upload to keep the file small.
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (file != null) setState(() => _photo = file);
  }

  // Collapses repeated whitespace so the stored text is always clean.
  String _clean(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');

  // 200.0 -> "200", 1.50 -> "1.5"
  String _formatQty(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  // Rounded-rectangle text boxes. The app theme defaults to pill shapes, so
  // every border is set here explicitly. The character counter is hidden
  // unless asked for.
  InputDecoration _decoration(
    String label, {
    String? hint,
    bool showCounter = false,
  }) {
    final scheme = Theme.of(context).colorScheme;

    OutlineInputBorder border(BorderSide side) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: side,
        );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: showCounter ? null : '',
      border: border(BorderSide.none),
      enabledBorder: border(BorderSide.none),
      focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
      errorBorder: border(BorderSide(color: scheme.error)),
      focusedErrorBorder: border(BorderSide(color: scheme.error, width: 2)),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    // Runs every field's validator. Stops here if any of them fail.
    if (!_formKey.currentState!.validate()) {
      context.showSnackBar('Please fix the highlighted fields.', isError: true);
      return;
    }

    // Always the same format: "<qty> <unit> <name>", one per line.
    // The parse and unit are safe because the validators already passed.
    final ingredientsText = _ingredients
        .map((i) => '${_formatQty(double.parse(i.qty.text))} ${i.unit} ${_clean(i.name.text)}')
        .join('\n');
    
    // Numbered lines: "1. ...", "2. ...".
    final stepsText = [
      for (var i = 0; i < _steps.length; i++) '${i + 1}. ${_clean(_steps[i].text.text)}',
    ].join('\n');

    setState(() => _submitting = true);

    try {
      final repo = ref.read(recipeSuggestionsRepositoryProvider);
      // The photo is uploaded first, since the suggestion needs its URL.
      final imageUrl = _photo == null ? null : await repo.uploadImage(_photo!.path);
      final description = _clean(_description.text);

      await repo.submit(
        name: _clean(_name.text),
        // The optional description is sent as null when left empty.
        description: description.isEmpty ? null : description,
        ingredientsText: ingredientsText,
        stepsText: stepsText,
        imageUrl: imageUrl,
        // null means the user chose not to be credited.
        contributorName: _showName ? _clean(_credit.text) : null,
      );

      // Makes the My Suggestions list reload so the new entry shows up.
      ref.invalidate(mySuggestionsProvider);
      if (!mounted) return;
      context.showSnackBar('Sent for review. Thank you!');
      context.pop();
    } on SuggestionLimitException {
      if (mounted) {
        context.showSnackBar('Daily limit reached. Try again tomorrow.', isError: true);
      }
    } catch (_) {
      // Any other failure gets one generic message.
      if (mounted) {
        context.showSnackBar('Could not send. Please try again.', isError: true);
      }
    } finally {
      // Re-enables the button whether the request worked or not.
      if (mounted) setState(() => _submitting = false);
    }
  }

  // Shared validator: fails if the cleaned text is shorter than min.
  String? _minLength(String? v, int min, [String message = 'Please fill this in']) =>
      _clean(v ?? '').length < min ? message : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suggest a Recipe', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      // Pinned above the phone's navigation buttons and the keyboard.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.4))),
          ),
          child: SizedBox(
            width: double.infinity,
            // Disabled while sending to prevent double submits.
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send for review'),
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          // Dragging the list closes the keyboard.
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Text(
              'Share a dish and our team will review it.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),

            // Dish name
            TextFormField(
              controller: _name,
              maxLength: 100,
              textCapitalization: TextCapitalization.words,
              // Blocks characters outside the allowed set as the user types.
              inputFormatters: [FilteringTextInputFormatter.allow(_nameAllowed)],
              decoration: _decoration('Dish name'),
              validator: (v) => _minLength(v, 2, 'Enter the dish name'),
            ),
            const SizedBox(height: _fieldGap),

            // Description
            TextFormField(
              controller: _description,
              maxLength: 300,
              maxLines: 3,
              minLines: 2,
              // Single paragraph only, so the stored text stays on one line.
              inputFormatters: [FilteringTextInputFormatter.deny(_noNewlines)],
              decoration: _decoration('Description (optional)', showCounter: true),
            ),
            const SizedBox(height: _sectionGap),

            // Ingredients
            Text('Ingredients', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            for (var index = 0; index < _ingredients.length; index++)
              _ingredientCard(index),
            // The add button disappears once the limit is reached.
            if (_ingredients.length < _maxIngredients)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _ingredients.add(_IngredientRow())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add ingredient'),
                ),
              ),
            const SizedBox(height: _sectionGap),

            // Steps
            Text('Steps', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            for (var index = 0; index < _steps.length; index++) _stepRow(index),
            if (_steps.length < _maxSteps)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _steps.add(_StepRow())),
                  icon: const Icon(Icons.add),
                  label: const Text('Add step'),
                ),
              ),
            const SizedBox(height: _sectionGap),

            // Photo (optional): preview, then a change button and a remove button.
            Text('Photo (optional)', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (_photo != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_fieldRadius),
                  child: Image.file(File(_photo!.path), height: 180, width: double.infinity, fit: BoxFit.cover),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _submitting ? null : _pickPhoto,
                    icon: const Icon(Icons.photo_outlined),
                    label: Text(_photo == null ? 'Add photo' : 'Change photo'),
                  ),
                ),
                if (_photo != null)
                  IconButton(
                    tooltip: 'Remove photo',
                    onPressed: _submitting ? null : () => setState(() => _photo = null),
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
            const SizedBox(height: _sectionGap),

            // Credit: the name field only appears, and is only validated,
            // while the switch is on.
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Credit me'),
              subtitle: const Text('Show my name if the recipe is added.'),
              value: _showName,
              onChanged: (v) => setState(() => _showName = v),
            ),
            if (_showName) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _credit,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                inputFormatters: [FilteringTextInputFormatter.allow(_nameAllowed)],
                decoration: _decoration('Your name'),
                validator: (v) => _showName ? _minLength(v, 2, 'Enter the name to show') : null,
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // One ingredient: name on top, quantity and unit below.
  Widget _ingredientCard(int index) {
    final row = _ingredients[index];

    return Card(
      key: row.key,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: row.name,
                    maxLength: 60,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [FilteringTextInputFormatter.allow(_nameAllowed)],
                    decoration: _decoration('Ingredient', hint: 'e.g. Pork belly'),
                    validator: (v) => _minLength(v, 2, 'Enter the ingredient'),
                  ),
                ),
                // The last remaining row can't be deleted. Removing a row
                // also disposes its controllers.
                IconButton(
                  tooltip: 'Remove ingredient',
                  onPressed: _ingredients.length == 1
                      ? null
                      : () => setState(() => _ingredients.removeAt(index).dispose()),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Right padding matches the delete button so the edges line up.
            Padding(
              padding: const EdgeInsets.only(right: 48),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: row.qty,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      // Digits and a dot only, at most 7 characters.
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        LengthLimitingTextInputFormatter(7),
                      ],
                      decoration: _decoration('Quantity'),
                      // Catches empty input, "0", and text like "1.2.3".
                      validator: (v) {
                        final n = double.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'Enter a number';
                        if (n > 10000) return 'Too large';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      // ignore: deprecated_member_use
                      value: row.unit,
                      isExpanded: true,
                      decoration: _decoration('Unit'),
                      items: [
                        for (final u in _units) DropdownMenuItem(value: u, child: Text(u)),
                      ],
                      onChanged: (u) => setState(() => row.unit = u),
                      validator: (u) => u == null ? 'Pick a unit' : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // One step: number badge, text box, and a delete button.
  Widget _stepRow(int index) {
    final row = _steps[index];

    return Padding(
      key: row.key,
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The number is the row's position, so it updates when a row
          // above is removed.
          Padding(
            padding: const EdgeInsets.only(top: 16, right: 12),
            child: CircleAvatar(radius: 12, child: Text('${index + 1}', style: const TextStyle(fontSize: 12))),
          ),
          Expanded(
            child: TextFormField(
              controller: row.text,
              maxLength: 300,
              minLines: 2,
              maxLines: 4,
              inputFormatters: [FilteringTextInputFormatter.deny(_noNewlines)],
              decoration: _decoration('Step ${index + 1}'),
              validator: (v) => _minLength(v, 3, 'Describe this step'),
            ),
          ),
          IconButton(
            tooltip: 'Remove step',
            onPressed: _steps.length == 1
                ? null
                : () => setState(() => _steps.removeAt(index).dispose()),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}