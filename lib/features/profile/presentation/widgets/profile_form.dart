import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_recommendation_app/app/colors.dart';
import 'package:meal_recommendation_app/core/constants/profile_options.dart';
import 'package:meal_recommendation_app/core/extensions/context_extension.dart';
import 'package:meal_recommendation_app/features/profile/data/models/profile_model.dart';
import 'package:meal_recommendation_app/features/profile/presentation/widgets/allergy_picker.dart';

// Validated values handed to the parent screen when the form is submitted.
// The screen turns this into a create or update request.
class ProfileFormData {
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final String sex;
  final double budgetPerMeal;
  final String cookingSkillLevel;
  final String physicalActivityLevel;
  final List<String> foodAllergies;
  final List<String> dislikedIngredients;
  // Only set if the user picked a new photo during this session.
  final File? profileImageFile;

  const ProfileFormData({
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.sex,
    required this.budgetPerMeal,
    required this.cookingSkillLevel,
    required this.physicalActivityLevel,
    required this.foodAllergies,
    required this.dislikedIngredients,
    this.profileImageFile,
  });
}

// Shared profile form. Used for first-time setup (empty) and for editing
// (prefilled through initialProfile). The form only validates and collects
// input. Saving is left to the parent through onSubmit.
class ProfileForm extends StatefulWidget {
  // null on the setup screen, the current profile on the edit screen.
  final ProfileModel? initialProfile;
  final String submitLabel;
  // Disables the submit button and shows a spinner while the parent saves.
  final bool isLoading;
  final Future<void> Function(ProfileFormData data) onSubmit;

  const ProfileForm({
    super.key,
    this.initialProfile,
    required this.submitLabel,
    required this.isLoading,
    required this.onSubmit,
  });

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _budgetPerMealController;

  // Chip and date selections are null until the user picks one. Submit
  // checks for this.
  DateTime? _dateOfBirth;
  String? _sex;
  String? _cookingSkillLevel;
  String? _physicalActivityLevel;
  late Set<String> _selectedAllergies;
  late Set<String> _selectedDislikedIngredients;

  // Newly picked photo. null means keep the existing one (if any).
  File? _pickedImage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    // Resized and compressed before upload to keep the file small.
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  @override
  void initState() {
    super.initState();

    final p = widget.initialProfile;

    // Prefills every field from the existing profile, or leaves it empty
    // when there is none.
    _firstNameController = TextEditingController(text: p?.firstName ?? '');
    _lastNameController = TextEditingController(text: p?.lastName ?? '');
    _budgetPerMealController = TextEditingController(
      text: p != null ? p.budgetPerMeal.toStringAsFixed(2) : '',
    );

    _dateOfBirth = p?.dateOfBirth;
    _sex = p?.sex;
    // Lowercased so it matches the option values in ProfileOptions.
    _cookingSkillLevel = p?.cookingSkillLevel.toLowerCase();
    _physicalActivityLevel = p?.physicalActivityLevel;
    _selectedAllergies = p?.foodAllergies.map((e) => e.allergy).toSet() ?? {};
    _selectedDislikedIngredients =
        p?.dislikedIngredients.map((e) => e.ingredient).toSet() ?? {};
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _budgetPerMealController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      // Opens on the current selection, or 18 years ago for a new user.
      initialDate: _dateOfBirth ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );

    if (picked != null) {
      setState(() => _dateOfBirth = picked);
    }
  }

  // Shared pill-shaped style for all text fields in the form.
  InputDecoration _fieldDecoration(String hint, {Widget? prefixIcon, String? prefixText}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InputDecoration(
      hintText: hint,
      prefixIcon: prefixIcon,
      prefixText: prefixText,
      filled: true,
      fillColor:
          isDark ? AppColors.darkInputBackground : AppColors.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(100),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(100),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(100),
        borderSide: const BorderSide(color: AppColors.burntOrange, width: 2),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.burntOrange,
        ),
      ),
    );
  }

  // Small info box shown under a chip row to explain the selected option.
  Widget _hintBox(String text) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.burntOrange.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.burntOrange,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.4,
                color: isDark
                    ? AppColors.darkSecondaryText
                    : AppColors.lightSecondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Single-select chips. The stored value stays as is, and labelBuilder only
  // changes what the user sees (for example "beginner" to "Beginner").
  Widget _choiceChipRow({
    required List<String> options,
    required String? selected,
    required ValueChanged<String> onSelected,
    String Function(String)? labelBuilder,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = option == selected;
        return ChoiceChip(
          label: Text(labelBuilder?.call(option) ?? option),
          selected: isSelected,
          onSelected: (_) => onSelected(option),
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
    );
  }

  // Validates the fields in order and stops at the first problem, showing
  // one snackbar. Only a fully valid form reaches onSubmit.
  void _submit() {
    // Closes the keyboard so the snackbar isn't hidden behind it.
    FocusScope.of(context).unfocus();

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final budgetText = _budgetPerMealController.text.trim();

    if (firstName.length < 2) {
      context.showSnackBar(
        'First name must be at least 2 characters.',
        isError: true,
      );
      return;
    }

    if (lastName.length < 2) {
      context.showSnackBar(
        'Last name must be at least 2 characters.',
        isError: true,
      );
      return;
    }

    if (_dateOfBirth == null) {
      context.showSnackBar('Please select your date of birth.', isError: true);
      return;
    }

    if (_sex == null) {
      context.showSnackBar('Please select your sex.', isError: true);
      return;
    }

    // tryParse returns null for text that isn't a number.
    final budgetPerMeal = double.tryParse(budgetText);
    if (budgetPerMeal == null || budgetPerMeal <= 0) {
      context.showSnackBar(
        'Please enter a valid budget per meal.',
        isError: true,
      );
      return;
    }

    if (_cookingSkillLevel == null) {
      context.showSnackBar(
        'Please select your cooking skill level.',
        isError: true,
      );
      return;
    }

    if (_physicalActivityLevel == null) {
      context.showSnackBar(
        'Please select your physical activity level.',
        isError: true,
      );
      return;
    }

    // The "!" is safe here because every nullable value was checked above.
    // Allergies and dislikes are optional, so they may be empty.
    widget.onSubmit(
      ProfileFormData(
        firstName: firstName,
        lastName: lastName,
        dateOfBirth: _dateOfBirth!,
        sex: _sex!,
        budgetPerMeal: budgetPerMeal,
        cookingSkillLevel: _cookingSkillLevel!,
        physicalActivityLevel: _physicalActivityLevel!,
        foodAllergies: _selectedAllergies.toList(),
        dislikedIngredients: _selectedDislikedIngredients.toList(),
        profileImageFile: _pickedImage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Personal Information'),

        // Tappable avatar. Shows the newly picked photo first, then the
        // saved one, then a placeholder icon.
        Center(
          child: GestureDetector(
            onTap: _pickImage,
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 64,
                  backgroundColor: AppColors.burntOrange.withValues(alpha: 0.15),
                  backgroundImage: _pickedImage != null
                      ? FileImage(_pickedImage!) as ImageProvider
                      : (widget.initialProfile?.profileImageUrl != null
                          ? CachedNetworkImageProvider(widget.initialProfile!.profileImageUrl!)
                          : null),
                  child: _pickedImage == null &&
                          widget.initialProfile?.profileImageUrl == null
                      ? const Icon(Icons.person, size: 60, color: AppColors.burntOrange)
                      : null,
                ),
                // Camera badge hinting that the photo can be changed.
                Positioned(
                  bottom: 0,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.burntOrange,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkBackground
                            : AppColors.lightBackground,
                        width: 2,
                      ),
                    ),
                    child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        TextField(
          controller: _firstNameController,
          textInputAction: TextInputAction.next,
          decoration: _fieldDecoration('First Name'),
        ),
        
        const SizedBox(height: 12),

        TextField(
          controller: _lastNameController,
          textInputAction: TextInputAction.next,
          decoration: _fieldDecoration('Last Name'),
        ),
        
        const SizedBox(height: 12),

        // Looks like a text field but opens the date picker instead of the
        // keyboard. An empty string leaves the "Date of Birth" hint showing.
        InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: _pickDateOfBirth,
          child: InputDecorator(
            decoration: _fieldDecoration(
              'Date of Birth',
              prefixIcon: const Icon(Icons.cake_outlined),
            ),
            child: Text(
              _dateOfBirth != null ? _formatDate(_dateOfBirth!) : '',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: _dateOfBirth != null
                    ? null
                    : (isDark
                        ? AppColors.darkSecondaryText
                        : AppColors.lightSecondaryText),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text('Sex', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _choiceChipRow(
          options: ProfileOptions.sexOptions,
          selected: _sex,
          onSelected: (value) => setState(() => _sex = value),
        ),

        const SizedBox(height: 20),
        _sectionTitle('Food Information'),

        TextField(
          controller: _budgetPerMealController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          decoration: _fieldDecoration('Budget Per Meal', prefixText: '₱ '),
        ),
        const SizedBox(height: 16),

        Text('Cooking Skill Level', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _choiceChipRow(
          options: ProfileOptions.cookingSkillLevels,
          selected: _cookingSkillLevel,
          labelBuilder: ProfileOptions.skillLabel,
          onSelected: (value) => setState(() => _cookingSkillLevel = value),
        ),

        // Explains the selected skill level. Hidden until one is chosen.
        if (ProfileOptions.skillHint(_cookingSkillLevel) != null)
          _hintBox(ProfileOptions.skillHint(_cookingSkillLevel)!),

        const SizedBox(height: 20),

        const SizedBox(height: 16),

        Text('Physical Activity Level', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        _choiceChipRow(
          options: ProfileOptions.physicalActivityLevels, 
          selected: _physicalActivityLevel,
          labelBuilder: ProfileOptions.activityLabel, 
          onSelected: (value) => 
            setState(() => _physicalActivityLevel = value),
        ),
        
        if (ProfileOptions.activityHint(_physicalActivityLevel) != null)
          _hintBox(ProfileOptions.activityHint(_physicalActivityLevel)!),

        const SizedBox(height: 28),

        // Allergies and dislikes use the same picker. The selection lives
        // in this form, and the picker reports changes through onChanged.
        Text('Food Allergies', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        AllergyPicker(
          selected: _selectedAllergies,
          onChanged: (value) => setState(() => _selectedAllergies = value),
          inputDecoration: _fieldDecoration('Add another allergy'),
        ),

        const SizedBox(height: 16),

        Text('Disliked Ingredients', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        AllergyPicker(
          forDislikes: true,
          selected: _selectedDislikedIngredients,
          onChanged: (value) =>
              setState(() => _selectedDislikedIngredients = value),
          inputDecoration: _fieldDecoration('Add another disliked ingredient'),
        ),

        const SizedBox(height: 28),

        // Disabled while saving to prevent double submits.
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: widget.isLoading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.burntOrange,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
              elevation: 0,
            ),
            child: widget.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    widget.submitLabel,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}