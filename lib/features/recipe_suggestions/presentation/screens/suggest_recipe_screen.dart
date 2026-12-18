import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/data/recipe_suggestions_dependencies.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/domain/entities/recipe_suggestion.dart';
import 'package:meal_recommendation_app/features/recipe_suggestions/presentation/providers/recipe_suggestions_provider.dart';

class SuggestRecipeScreen extends ConsumerStatefulWidget {
  const SuggestRecipeScreen({super.key});

  @override
  ConsumerState<SuggestRecipeScreen> createState() => _SuggestRecipeScreenState();
}

class _SuggestRecipeScreenState extends ConsumerState<SuggestRecipeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _ingredients = TextEditingController();
  final _steps = TextEditingController();
  final _credit = TextEditingController();

  XFile? _photo;
  bool _showName = true;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _ingredients.dispose();
    _steps.dispose();
    _credit.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 80,
    );
    if (file != null) setState(() => _photo = file);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    try {
      final repo = ref.read(recipeSuggestionsRepositoryProvider);
      final imageUrl = _photo == null ? null : await repo.uploadImage(_photo!.path);

      await repo.submit(
        name: _name.text.trim(),
        description: _description.text.trim().isEmpty ? null : _description.text.trim(),
        ingredientsText: _ingredients.text.trim(),
        stepsText: _steps.text.trim(),
        imageUrl: imageUrl,
        contributorName: _showName ? _credit.text.trim() : null,
      );

      ref.invalidate(mySuggestionsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thank you! Your recipe was sent for review.')),
      );
      context.pop();
    } on SuggestionLimitException {
      if (mounted) {
        context.showErrorSnackBar('Daily limit reached. Please try again tomorrow.');
      }
    } catch (_) {
      if (mounted) context.showErrorSnackBar('Could not send your recipe. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _required(String? v, {int min = 2}) =>
      (v == null || v.trim().length < min) ? 'Please fill this in' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suggest a Recipe', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Share a budget-friendly dish. Our team will review it and may add it to Nutripid.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              maxLength: 150,
              decoration: const InputDecoration(labelText: 'Dish name', border: OutlineInputBorder()),
              validator: _required,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _description,
              maxLength: 1000,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Short description (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _ingredients,
              maxLength: 3000,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'Ingredients',
                hintText: 'One per line, e.g.\n200 g pork\n1 pc onion',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => _required(v, min: 3),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _steps,
              maxLength: 5000,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Steps',
                hintText: 'One step per line',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => _required(v, min: 3),
            ),
            const SizedBox(height: 8),
            if (_photo != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_photo!.path), height: 180, fit: BoxFit.cover),
              ),
            OutlinedButton.icon(
              onPressed: _submitting ? null : _pickPhoto,
              icon: const Icon(Icons.photo_outlined),
              label: Text(_photo == null ? 'Add a photo (optional)' : 'Change photo'),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Credit me as the contributor'),
              subtitle: const Text('Your name will appear in the meal description if it is added.'),
              value: _showName,
              onChanged: (v) => setState(() => _showName = v),
            ),
            if (_showName)
              TextFormField(
                controller: _credit,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Name to show',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => _showName ? _required(v) : null,
              ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send for review'),
            ),
          ],
        ),
      ),
    );
  }
}