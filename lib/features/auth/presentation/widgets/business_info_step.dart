import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:unity/features/auth/data/models/category_model.dart';

class BusinessInfoStep extends StatefulWidget {
  const BusinessInfoStep({super.key});

  @override
  State<BusinessInfoStep> createState() => _BusinessInfoStepState();
}

class _BusinessInfoStepState extends State<BusinessInfoStep> {
  final _formKey = GlobalKey<FormState>();
  CategoryModel? _selectedMainCategory;
  CategoryModel? _selectedSubCategory;
  late final TextEditingController _businessNameController;
  late final TextEditingController _mainCategoryController;
  late final TextEditingController _subCategoryController;
  late final TextEditingController _referralController;

  @override
  void initState() {
    super.initState();
    final params = context.read<RegisterBloc>().state.params;
    _businessNameController = TextEditingController(text: params.businessName);
    _mainCategoryController = TextEditingController();
    _subCategoryController = TextEditingController();
    _referralController = TextEditingController(text: params.referralCode);

    // Fetch main categories if not already fetched
    context.read<RegisterBloc>().add(const FetchMainCategories());
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _mainCategoryController.dispose();
    _subCategoryController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  void _onRegister() {
    if (_formKey.currentState!.validate()) {
      context.read<RegisterBloc>().add(
        UpdateBusinessInfo(
          businessName: _businessNameController.text.trim(),
          mainBusinessCategoryId: _selectedMainCategory?.id.toString() ?? '',
          businessCategoryId: _selectedSubCategory?.id.toString() ?? '',
          referralCode: _referralController.text.trim(),
        ),
      );
      context.read<RegisterBloc>().add(const SubmitRegistration());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegisterBloc, RegisterState>(
      builder: (context, state) {
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _businessNameController,
                label: 'Business Name',
                hint: 'Enter your business name',
                validator: (value) => value?.isEmpty ?? true
                    ? 'Business name is required'
                    : null,
              ),
              const SizedBox(height: 16),
              _buildDropdownLabel('Main Business Category'),
              const SizedBox(height: 8),
              _buildSearchableDropdown(
                controller: _mainCategoryController,
                hint: 'Search Main Category',
                suggestions: state.mainCategories,
                onSelected: (category) {
                  setState(() {
                    _selectedMainCategory = category;
                    _mainCategoryController.text = category.name;
                    _selectedSubCategory = null;
                    _subCategoryController.clear();
                  });
                  context.read<RegisterBloc>().add(
                    FetchSubCategories(category.id),
                  );
                },
                validator: (val) => _selectedMainCategory == null
                    ? 'Main category is required'
                    : null,
              ),
              const SizedBox(height: 16),
              _buildDropdownLabel('Sub Business Category'),
              const SizedBox(height: 8),
              _buildSearchableDropdown(
                controller: _subCategoryController,
                hint: _selectedMainCategory == null
                    ? 'Select Main Category first'
                    : 'Search Sub Category',
                suggestions: state.subCategories,
                enabled: _selectedMainCategory != null,
                onSelected: (category) {
                  setState(() {
                    _selectedSubCategory = category;
                    _subCategoryController.text = category.name;
                  });
                },
                validator: (val) => _selectedSubCategory == null
                    ? 'Sub category is required'
                    : null,
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _referralController,
                label: 'Referral Code',
                hint: 'Enter referral code',
                textCapitalization: TextCapitalization.characters,
                // validator: (value) =>
                //     value?.isEmpty ?? true ? 'Referral code is required' : null,
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: PrimaryPillButton(
                      label: 'Back',
                      onPressed: () => context.read<RegisterBloc>().add(
                        const PreviousStep(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: BlocBuilder<RegisterBloc, RegisterState>(
                      builder: (context, state) {
                        return PrimaryPillButton(
                          label: 'Submit',
                          onPressed: state.status == RegisterStatus.loading
                              ? null
                              : _onRegister,
                          isLoading: state.status == RegisterStatus.loading,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDropdownLabel(String label) {
    return Text(
      label,
      style: AppTypography.inputLabel.withColor(Colors.grey.shade700),
    );
  }

  Widget _buildSearchableDropdown({
    required TextEditingController controller,
    required String hint,
    required List<CategoryModel> suggestions,
    required void Function(CategoryModel) onSelected,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return TypeAheadField<CategoryModel>(
      controller: controller,
      suggestionsCallback: (search) {
        if (!enabled) return [];
        return suggestions
            .where(
              (cat) => cat.name.toLowerCase().contains(search.toLowerCase()),
            )
            .toList();
      },
      builder: (context, ctrl, focusNode) {
        return TextFormField(
          controller: ctrl,
          focusNode: focusNode,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.inputHint.withColor(Colors.grey.shade400),
            filled: true,
            fillColor: enabled ? Colors.white : Colors.grey.shade100,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.grey),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
          ),
          validator: validator,
        );
      },
      itemBuilder: (context, category) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
          ),
          child: ListTile(
            title: Text(category.name, style: AppTypography.body),
            dense: true,
          ),
        );
      },
      onSelected: onSelected,
      emptyBuilder: (context) => Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Text('No category found', style: AppTypography.body),
      ),
      decorationBuilder: (context, child) => Material(
        type: MaterialType.card,
        elevation: 4,
        borderRadius: BorderRadius.circular(10),
        child: child,
      ),
    );
  }
}
