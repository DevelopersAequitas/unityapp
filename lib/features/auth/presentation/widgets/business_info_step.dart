import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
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

  void _showSearchableSelectionBottomSheet({
    required String title,
    required bool isSubCategory,
    required List<CategoryModel> items,
    required void Function(CategoryModel) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SearchBottomSheet(
          title: title,
          isSubCategory: isSubCategory,
          items: items,
          onSelected: onSelected,
        );
      },
    );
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
                validator: (value) =>
                    value?.isEmpty ?? true ? 'Business name is required' : null,
              ),
              const SizedBox(height: 16),
              _buildSelectionField(
                label: 'Main Business Category',
                hint: 'Select Main Category',
                controller: _mainCategoryController,
                onTap: () {
                  _showSearchableSelectionBottomSheet(
                    title: 'Select Main Business Category',
                    isSubCategory: false,
                    items: state.mainCategories,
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
                  );
                },
                validator: (val) => _selectedMainCategory == null
                    ? 'Main category is required'
                    : null,
              ),
              const SizedBox(height: 16),
              _buildSelectionField(
                label: 'Sub Business Category',
                hint: _selectedMainCategory == null
                    ? 'Select Main Category first'
                    : 'Select Sub Category',
                controller: _subCategoryController,
                enabled: _selectedMainCategory != null,
                onTap: () {
                  _showSearchableSelectionBottomSheet(
                    title: 'Select Sub Business Category',
                    isSubCategory: true,
                    items: state.subCategories,
                    onSelected: (category) {
                      setState(() {
                        _selectedSubCategory = category;
                        _subCategoryController.text = category.name;
                      });
                    },
                  );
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

  Widget _buildSelectionField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required void Function() onTap,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDropdownLabel(label),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: enabled ? onTap : null,
          child: AbsorbPointer(
            child: TextFormField(
              controller: controller,
              enabled: enabled,
              readOnly: true,
              style: AppTypography.body,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppTypography.inputHint.withColor(
                  Colors.grey.shade400,
                ),
                filled: true,
                fillColor: enabled ? Colors.white : Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                suffixIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: Colors.grey,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: Colors.grey.shade300,
                    width: 1.5,
                  ),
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
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBottomSheet extends StatefulWidget {
  final String title;
  final bool isSubCategory;
  final List<CategoryModel> items;
  final void Function(CategoryModel) onSelected;

  const _SearchBottomSheet({
    required this.title,
    required this.isSubCategory,
    required this.items,
    required this.onSelected,
  });

  @override
  State<_SearchBottomSheet> createState() => _SearchBottomSheetState();
}

class _SearchBottomSheetState extends State<_SearchBottomSheet> {
  late List<CategoryModel> _filteredItems;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _filteredItems = widget.items;
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredItems = widget.items
          .where((item) => item.name.toLowerCase().contains(query))
          .toList();
    });
  }

  Widget _buildList(List<CategoryModel> filtered) {
    if (filtered.isEmpty) {
      return Center(
        child: Text(
          'No results found',
          style: AppTypography.body.copyWith(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final item = filtered[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: ListTile(
            title: Text(
              item.name,
              style: AppTypography.body.copyWith(fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: Colors.grey,
              size: 18,
            ),
            onTap: () {
              widget.onSelected(item);
              Navigator.pop(context);
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.title,
            style: AppTypography.titleSmall.medium.copyWith(
              color: AppColor.headingtext,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search...',
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              filled: true,
              fillColor: Colors.grey.shade50,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColor.buttonbackgroundcolor,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: widget.isSubCategory
                ? BlocBuilder<RegisterBloc, RegisterState>(
                    builder: (context, blocState) {
                      final query = _searchController.text.toLowerCase();
                      final filtered = blocState.subCategories
                          .where(
                            (item) => item.name.toLowerCase().contains(query),
                          )
                          .toList();

                      if (blocState.subCategories.isEmpty) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColor.buttonbackgroundcolor,
                          ),
                        );
                      }

                      return _buildList(filtered);
                    },
                  )
                : _buildList(_filteredItems),
          ),
        ],
      ),
    );
  }
}
