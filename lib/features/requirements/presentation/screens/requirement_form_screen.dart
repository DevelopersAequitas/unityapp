import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/profile_service.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:iconsax/iconsax.dart';
import 'package:unity/widgets/form_discard_barrier.dart';

class RequirementFormScreen extends StatefulWidget {
  const RequirementFormScreen({super.key});

  @override
  State<RequirementFormScreen> createState() => _RequirementFormScreenState();
}

class _RequirementFormScreenState extends State<RequirementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final ProfileService _profileService = ProfileService();

  String? _selectedRegion;
  String? _selectedCategory;
  File? _selectedImage;
  String? _uploadedMediaId;
  bool _isUploadingImage = false;

  final List<String> _categories = [
    'Business Leads',
    'Partnership Opportunities',
    'Job Opportunities',
    'Service Providers',
    'Investment Opportunities',
    'Other',
  ];

  final List<String> _regions = [
    'North India',
    'South India',
    'East India',
    'West India',
    'Central India',
    'Northeast India',
  ];

  final TextEditingController _cityController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadIndiaCities();
  }

  Future<void> _loadIndiaCities() async {
    try {
      _cachedIndiaCities ??= await csc.getCountryCities('IN');
    } catch (_) {}
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _handleImagePick() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        setState(() {
          _selectedImage = file;
          _uploadedMediaId = null;
        });
        await _uploadImage(file);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColor.error),
      );
    }
  }

  Future<void> _uploadImage(File file) async {
    setState(() => _isUploadingImage = true);
    try {
      final result = await _profileService.uploadFile(file);
      if (result['success'] == true) {
        setState(() {
          _uploadedMediaId = result['file_id']?.toString();
          _isUploadingImage = false;
        });
      } else {
        setState(() => _isUploadingImage = false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Upload failed')),
        );
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    context.read<RequirementBloc>().add(
      CreateRequirementEvent(
        subject: _subjectController.text.trim(),
        description: _descriptionController.text.trim(),
        category: _selectedCategory!,
        regionLabel: _selectedRegion!,
        cityName: _cityController.text.trim(),
        mediaId: _uploadedMediaId,
      ),
    );
  }

  static List<csc.City>? _cachedIndiaCities;

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _subjectController.text.trim().isNotEmpty ||
          _descriptionController.text.trim().isNotEmpty ||
          _selectedCategory != null ||
          _selectedRegion != null ||
          _cityController.text.trim().isNotEmpty ||
          _selectedImage != null,
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: SharedAppBar(title: const Text('Add Requirement')),
        body: BlocConsumer<RequirementBloc, RequirementState>(
          listener: (context, state) {
            if (state is RequirementSuccess) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message)));
              Navigator.pop(context, true);
            } else if (state is RequirementError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColor.error,
                ),
              );
            }
          },
          builder: (context, state) {
            final isLoading = state is RequirementLoading && !_isUploadingImage;

            return Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTextField(
                      controller: _subjectController,
                      label: 'Subject *',
                      hint: 'Enter subject (Required)',
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Subject is required'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    _buildTextField(
                      controller: _descriptionController,
                      label: 'Description *',
                      hint: 'Enter description (Required)',
                      maxLines: 5,
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Description is required'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    _buildSectionHeader('Media (Optional)'),
                    const SizedBox(height: 16),
                    _buildImageUploadArea(),
                    const SizedBox(height: 24),
                    _buildDropdown(
                      label: 'Category *',
                      value: _selectedCategory,
                      items: _categories,
                      hint: 'Select Category (Required)',
                      onChanged: (v) => setState(() => _selectedCategory = v),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Category is required'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    _buildDropdown(
                      label: 'Region *',
                      value: _selectedRegion,
                      items: _regions,
                      hint: 'Select Region (Required)',
                      onChanged: (v) => setState(() => _selectedRegion = v),
                      validator: (v) => (v == null || v.isEmpty)
                          ? 'Region is required'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('City *', style: AppTypography.inputLabel),
                        const SizedBox(height: 8),
                        TypeAheadField<csc.City>(
                          controller: _cityController,
                          direction: VerticalDirection.down,
                          autoFlipDirection: false,
                          suggestionsCallback: (search) async {
                            String query = search.trim();
                            if (query.contains(',')) {
                              query = query.split(',').first.trim();
                            }
                            if (query.length < 3) return null;
                            _cachedIndiaCities ??= await csc.getCountryCities(
                              'IN',
                            );
                            return _cachedIndiaCities!
                                .where(
                                  (city) => city.name.toLowerCase().contains(
                                    query.toLowerCase(),
                                  ),
                                )
                                .take(10)
                                .toList();
                          },
                          constraints: const BoxConstraints(maxHeight: 200),
                          builder: (context, controller, focusNode) {
                            return TextFormField(
                              controller: controller,
                              focusNode: focusNode,
                              scrollPadding: const EdgeInsets.only(bottom: 220),
                              decoration: InputDecoration(
                                hintText: 'Search city (Required)',
                                filled: true,
                                fillColor: Colors.white,
                                prefixIcon: const Icon(Iconsax.location),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: Colors.grey.shade300,
                                  ),
                                ),
                              ),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'City is required'
                                  : null,
                            );
                          },
                          itemBuilder: (context, city) {
                            return ListTile(
                              leading: const Icon(Iconsax.location, size: 16),
                              title: Text(city.name, style: AppTypography.body),
                              subtitle: Text(
                                '${city.stateCode}, ${city.countryCode}',
                                style: AppTypography.body
                                    .withSize(10)
                                    .withColor(Colors.grey),
                              ),
                              dense: true,
                            );
                          },
                          onSelected: (city) {
                            _cityController.text =
                                '${city.name}, ${city.countryCode}';
                          },
                          debounceDuration: const Duration(milliseconds: 300),
                          emptyBuilder: (context) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('No city found'),
                            );
                          },
                          decorationBuilder: (context, child) => Material(
                            type: MaterialType.card,
                            color: Colors.white,
                            elevation: 4,
                            borderRadius: BorderRadius.circular(12),
                            child: child,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (isLoading || _isUploadingImage)
                            ? null
                            : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Submit',
                                style: AppTypography.button.withColor(
                                  Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 220),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) =>
      Text(title, style: AppTypography.titleSmall);

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.inputLabel),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String? value,
    required List<String> items,
    required String hint,
    required void Function(String?) onChanged,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.inputLabel),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          hint: Text(hint),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildImageUploadArea() {
    return InkWell(
      onTap: _handleImagePick,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300, width: 2),
        ),
        child: Column(
          children: [
            if (_selectedImage != null)
              SizedBox(
                height: 150,
                child: Image.file(_selectedImage!, fit: BoxFit.cover),
              )
            else
              const Icon(
                Icons.cloud_upload,
                size: 48,
                color: AppColor.buttonbackgroundcolor,
              ),
            const SizedBox(height: 12),
            if (_isUploadingImage)
              const CircularProgressIndicator()
            else
              Text(
                _selectedImage == null
                    ? 'Click to upload image (Optional)'
                    : 'Change Image',
                style: AppTypography.body.medium.withColor(
                  AppColor.buttonbackgroundcolor,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
