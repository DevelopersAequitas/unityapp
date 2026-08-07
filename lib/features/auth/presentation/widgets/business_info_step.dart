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
  CategoryModel? _selectedLevel4Category;

  late final TextEditingController _businessNameController;
  late final TextEditingController _mainCategoryController;
  late final TextEditingController _level4CategoryController;
  late final TextEditingController _referralController;

  List<CategoryModel> _level4Categories = [];
  bool _isLoadingLevel4 = false;
  bool _isOtherSelected = false;
  late final TextEditingController _otherCategoryNameController;

  @override
  void initState() {
    super.initState();
    final params = context.read<RegisterBloc>().state.params;
    _businessNameController = TextEditingController(text: params.businessName);
    _mainCategoryController = TextEditingController();
    _level4CategoryController = TextEditingController();
    _otherCategoryNameController = TextEditingController();
    _referralController = TextEditingController(text: params.referralCode);

    // Fetch main categories if not already fetched
    context.read<RegisterBloc>().add(const FetchMainCategories());
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _mainCategoryController.dispose();
    _level4CategoryController.dispose();
    _otherCategoryNameController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  Future<void> _fetchLevel4CategoriesForMain(int mainCategoryId) async {
    setState(() {
      _isLoadingLevel4 = true;
      _level4Categories = [];
      _selectedLevel4Category = null;
      _isOtherSelected = false;
      _level4CategoryController.clear();
      _otherCategoryNameController.clear();
    });

    try {
      final registerBloc = context.read<RegisterBloc>();
      final result = await registerBloc.getSubCategoriesUseCase(mainCategoryId);
      if (result.isSuccess && result.successData != null && mounted) {
        final fetched = result.successData ?? [];
        final hasOther = fetched.any(
          (c) => c.name.trim().toLowerCase() == 'other' || c.name.trim().toLowerCase() == 'others',
        );
        final list = List<CategoryModel>.from(fetched);
        if (!hasOther) {
          list.add(CategoryModel(id: -1, name: 'Other'));
        }
        setState(() {
          _level4Categories = list;
        });
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _isLoadingLevel4 = false;
      });
    }
  }

  void _onRegister() {
    if (_formKey.currentState!.validate()) {
      final isOther = _isOtherSelected ||
          (_selectedLevel4Category != null &&
              (_selectedLevel4Category!.name.trim().toLowerCase() == 'other' ||
                  _selectedLevel4Category!.name.trim().toLowerCase() == 'others'));

      final subCategoryId = isOther
          ? 'other'
          : (_selectedLevel4Category?.id.toString() ?? _level4CategoryController.text.trim());

      final otherCategoryName = isOther ? _otherCategoryNameController.text.trim() : '';

      context.read<RegisterBloc>().add(
        UpdateBusinessInfo(
          businessName: _businessNameController.text.trim(),
          mainBusinessCategoryId: _selectedMainCategory?.id.toString() ?? '',
          businessCategoryId: subCategoryId,
          isOtherCategory: isOther,
          otherCategoryName: otherCategoryName,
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
        return SearchBottomSheet(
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
                      });
                      _fetchLevel4CategoriesForMain(category.id);
                    },
                  );
                },
                validator: (val) => _selectedMainCategory == null
                    ? 'Main category is required'
                    : null,
              ),
              const SizedBox(height: 16),
              if (_selectedMainCategory != null &&
                  (_selectedMainCategory!.name.trim().toLowerCase() == 'other' ||
                      _selectedMainCategory!.name.trim().toLowerCase() == 'others'))
                CustomTextField(
                  controller: _otherCategoryNameController,
                  label: 'Sub Business Category Name',
                  hint: 'Enter your sub business category name',
                  validator: (value) =>
                      value?.trim().isEmpty ?? true ? 'Sub category is required' : null,
                )
              else ...[
                _buildSelectionField(
                  label: 'Sub Business Category',
                  hint: _selectedMainCategory == null
                      ? 'Select Main Category first'
                      : (_isLoadingLevel4
                            ? 'Loading...'
                            : 'Select Sub Business Category'),
                  controller: _level4CategoryController,
                  enabled: _selectedMainCategory != null && !_isLoadingLevel4,
                  onTap: () {
                    _showSearchableSelectionBottomSheet(
                      title: 'Select Sub Business Category',
                      isSubCategory: true,
                      items: _level4Categories,
                      onSelected: (category) {
                        final isOther = category.name.trim().toLowerCase() == 'other' ||
                            category.name.trim().toLowerCase() == 'others' ||
                            category.id == -1;
                        setState(() {
                          _selectedLevel4Category = category;
                          _level4CategoryController.text = category.name;
                          _isOtherSelected = isOther;
                        });
                      },
                    );
                  },
                  validator: (val) => (!_isOtherSelected &&
                          _selectedLevel4Category == null &&
                          _level4CategoryController.text.trim().isEmpty)
                      ? 'Sub category is required'
                      : null,
                ),
                if (_isOtherSelected) ...[
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _otherCategoryNameController,
                    label: 'Specify Other Category Name',
                    hint: 'e.g. Robotics & Automation',
                    validator: (value) =>
                        value?.trim().isEmpty ?? true ? 'Category name is required' : null,
                  ),
                ],
              ],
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
                  borderSide: BorderSide(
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

class SearchBottomSheet extends StatefulWidget {
  final String title;
  final bool isSubCategory;
  final List<CategoryModel> items;
  final void Function(CategoryModel) onSelected;

  const SearchBottomSheet({super.key, 
    required this.title,
    required this.isSubCategory,
    required this.items,
    required this.onSelected,
  });

  @override
  State<SearchBottomSheet> createState() => _SearchBottomSheetState();
}

class _SearchBottomSheetState extends State<SearchBottomSheet> {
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
                borderSide: BorderSide(
                  color: AppColor.buttonbackgroundcolor,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildList(_filteredItems)),
        ],
      ),
    );
  }
}
