import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/utils/ingredient_display.dart';
import 'package:meal_recommendation_app/features/pantry/data/models/ingredient_suggestion_model.dart';
import 'package:meal_recommendation_app/features/pantry/data/models/pantry_item_model.dart';
import 'package:meal_recommendation_app/features/pantry/data/pantry_dependencies.dart';

// What the dialog returns when the user taps Add/Save. Pantry screen turns
// it into a create or update request.
class PantryItemFormResult {
  final String ingredient;
  final double quantity;
  final String unit;

  const PantryItemFormResult({
    required this.ingredient,
    required this.quantity,
    required this.unit,
  });
}

// One dialog for both adding a new pantry item and editing an existing one.
// Passing an item switches it to edit mode.
class AddPantryItemDialog extends ConsumerStatefulWidget {
  final PantryItemModel? item;

  const AddPantryItemDialog({super.key, this.item});

  @override
  ConsumerState<AddPantryItemDialog> createState() =>
      _AddPantryItemDialogState();
}

class _AddPantryItemDialogState extends ConsumerState<AddPantryItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _ingredientController;
  late final TextEditingController _quantityController;
  late final FocusNode _ingredientFocusNode;

  Timer? _debounce;

  String? _selectedUnit;

  // Becomes true the first time the user taps Add/Save. The "select a unit"
  // error only shows after that, so a fresh dialog doesn't open with an
  // error already showing.
  bool _submitted = false;

  // Set once the user picks a suggestion with known units. Null means
  // "no ingredient-specific units known yet" — falls back to
  // allUnitsProvider's full list (all units used across every meal).
  List<String>? _availableUnitsOverride;

  // The real canonical (snake_case) ingredient name to submit, if we
  // have one — set when editing an existing item, or when the user
  // picks a suggestion. Cleared the moment the user edits the field
  // text away from that selection, since the field no longer reflects
  // a known ingredient at that point.
  String? _selectedIngredientRaw;

  bool get isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    // When editing, prefill every field from the existing item.
    final initialRaw = widget.item?.ingredient;
    _ingredientController = TextEditingController(
      text: initialRaw != null ? formatIngredientName(initialRaw) : '',
    );
    _selectedIngredientRaw = initialRaw;
    _quantityController = TextEditingController(
      text: widget.item != null ? widget.item!.displayQuantity : '',
    );
    _selectedUnit = widget.item?.unit;
    _ingredientFocusNode = FocusNode();
    _ingredientController.addListener(_onIngredientTextChanged);
  }

  // Invalidates the tracked canonical ingredient name if the user
  // types something that no longer matches the last selection/prefill
  // — otherwise a manual edit after selecting a suggestion would still
  // submit the *old* ingredient instead of what's actually in the field.
  void _onIngredientTextChanged() {
    if (_selectedIngredientRaw == null) return;
    if (_ingredientController.text !=
        formatIngredientName(_selectedIngredientRaw!)) {
      setState(() => _selectedIngredientRaw = null);
    }
  }

  @override
  void dispose() {
    // Cancel the pending search so it can't fire after the dialog closes.
    _debounce?.cancel();
    _ingredientController.removeListener(_onIngredientTextChanged);
    _ingredientController.dispose();
    _quantityController.dispose();
    _ingredientFocusNode.dispose();
    super.dispose();
  }

  // Debounces network calls so we don't hit the backend on every keystroke.
  // `RawAutocomplete` internally discards results from stale (superseded)
  // calls, so we don't need extra race-condition handling here.
  Future<List<IngredientSuggestionModel>> _fetchSuggestions(String query) {
    _debounce?.cancel();

    if (query.trim().isEmpty) return Future.value(const []);

    // A Completer lets us return a Future now and finish it after the
    // 300 ms wait, so each new keystroke restarts the timer.
    final completer = Completer<List<IngredientSuggestionModel>>();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final datasource = ref.read(ingredientSuggestionDatasourceProvider);
        final results = await datasource.search(query);
        if (!completer.isCompleted) completer.complete(results);
      } catch (_) {
        // A failed search just shows no suggestions. The user can still
        // type the ingredient by hand.
        if (!completer.isCompleted) completer.complete(const []);
      }
    });
    return completer.future;
  }

  // Called when the user picks a suggestion. If every meal using this
  // ingredient agrees on one unit, auto-select it — otherwise switch
  // the chip list to just this ingredient's known units and let the
  // user pick, since we don't want to silently guess wrong.
  void _onIngredientSelected(IngredientSuggestionModel selection) {
    setState(() {
      _availableUnitsOverride =
          selection.units.isNotEmpty ? selection.units : null;
      _selectedUnit = selection.hasSingleUnit ? selection.units.first : null;
      _selectedIngredientRaw = selection.ingredient;
    });
  }

  void _submit() {
    // Remember that the user tried to submit. The setState also rebuilds the
    // dialog so the unit error can appear.
    setState(() => _submitted = true);

    // Runs the validators on the text fields. The unit chips aren't form
    // fields, so they are checked separately below.
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUnit == null) return;

    // Prefer the real canonical name from a selection/prefill; only fall
    // back to guessing one from typed text if the user never picked a
    // suggestion (a genuinely new ingredient).
    final ingredientToSubmit = _selectedIngredientRaw ??
        toCanonicalIngredientName(_ingredientController.text.trim());

    // Hand the result back to the screen that opened the dialog.
    Navigator.of(context).pop(
      PantryItemFormResult(
        ingredient: ingredientToSubmit,
        quantity: double.parse(_quantityController.text.trim()),
        unit: _selectedUnit!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allUnitsAsync = ref.watch(allUnitsProvider);
    final fallbackUnits = allUnitsAsync.value ?? const [];
    // Units for the picked ingredient if known, otherwise every unit.
    final availableUnits = _availableUnitsOverride ?? fallbackUnits;
    // Only show the error after the user has tried to submit. It disappears
    // again as soon as a unit is picked.
    final showUnitError = _submitted && _selectedUnit == null;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.burntOrange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.kitchen_outlined,
              color: AppColors.burntOrange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Text(isEditing ? 'Edit Item' : 'Add Item'),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        // Scrollable so the dialog fits when the keyboard is open.
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
                children: [
                  // Autocomplete field: suggests ingredients from the
                  // backend while the user types.
                  RawAutocomplete<IngredientSuggestionModel>(
                    textEditingController: _ingredientController,
                    focusNode: _ingredientFocusNode,
                    displayStringForOption: (option) => option.displayName,
                    optionsBuilder: (textEditingValue) =>
                        _fetchSuggestions(textEditingValue.text),
                    onSelected: _onIngredientSelected,
                    fieldViewBuilder:
                        (context, controller, focusNode, onFieldSubmitted) {
                      return TextFormField(
                        controller: controller,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          hintText: 'Ingredient',
                          prefixIcon: Icon(Icons.search, color: AppColors.burntOrange),
                        ),
                        textCapitalization: TextCapitalization.sentences,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          return null;
                        },
                      );
                    },
                    // Custom dropdown, capped at 200 px so it never covers
                    // the whole dialog.
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4,
                          borderRadius: BorderRadius.circular(16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 200),
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final option = options.elementAt(index);
                                return ListTile(
                                  leading: const Icon(
                                    Icons.circle,
                                    size: 6,
                                    color: AppColors.burntOrange,
                                  ),
                                  title: Text(option.displayName),
                                  // Shows the units this ingredient is
                                  // used with.
                                  subtitle: Text(option.units.join(', ')),
                                  onTap: () => onSelected(option),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _quantityController,
                    decoration: const InputDecoration(
                      hintText: 'Quantity',
                      prefixIcon: Icon(Icons.numbers_rounded, color: AppColors.burntOrange),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Required';
                      }
                      // Must be a number greater than zero.
                      final parsed = double.tryParse(value.trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid quantity';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Unit', style: Theme.of(context).textTheme.labelLarge),
                  ),
                  const SizedBox(height: 8),
                  // Spinner only while the full unit list is loading and no
                  // ingredient-specific units are available yet.
                  if (allUnitsAsync.isLoading && _availableUnitsOverride == null)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.burntOrange,
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableUnits.map((unit) {
                        final isSelected = unit == _selectedUnit;
                        return ChoiceChip(
                          label: Text(unit),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedUnit = unit),
                          selectedColor: AppColors.burntOrange,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : null,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: isSelected ? AppColors.burntOrange : Colors.transparent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  if (showUnitError) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Please select a unit',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ),
          ),
  
          
      actions: [
        // Popping with no value tells the screen the user cancelled.
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 24),
          ),
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}