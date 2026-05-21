import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/features/feedback/domain/entities/feedback_category.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_bloc.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_event.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_state.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _questionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final ProfileService _profileService = ProfileService();

  String? _selectedCategory;
  final List<XFile> _attachments = [];
  final List<String> _uploadedMediaIds = [];
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    // Check if the user has already submitted feedback
    context.read<FeedbackBloc>().add(const CheckFeedbackStatusEvent());
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        final fileSize = await file.length();
        if (fileSize > 10 * 1024 * 1024) {
          if (mounted) {
            AppSnackBar.showError(context, 'File Size Exceeds 10MB Limit');
          }
          return;
        }

        setState(() {
          _attachments.add(image);
          _isUploadingImage = true;
        });

        // Upload image immediately after selection
        try {
          final uploadResult = await _profileService.uploadFile(file);
          if (mounted) {
            if (uploadResult['success'] == true) {
              final fileId = uploadResult['file_id']?.toString();
              if (fileId != null) {
                while (_uploadedMediaIds.length < _attachments.length) {
                  _uploadedMediaIds.add('');
                }
                _uploadedMediaIds[_attachments.length - 1] = fileId;
              }
              AppSnackBar.showSuccess(context, 'Image Uploaded Successfully');
            } else {
              AppSnackBar.showError(
                context,
                uploadResult['message'] ?? 'Failed To Upload Image',
              );
            }
          }
        } catch (e) {
          if (mounted) {
            AppSnackBar.showError(
              context,
              'Error Uploading Image: ${e.toString()}',
            );
          }
        } finally {
          if (mounted) {
            setState(() {
              _isUploadingImage = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error Picking Image: ${e.toString()}');
      }
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
      if (index < _uploadedMediaIds.length) {
        _uploadedMediaIds.removeAt(index);
      }
    });
  }

  void _handleAddAttachment() {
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

  void _handleSubmit() {
    if (_formKey.currentState!.validate()) {
      if (_selectedCategory == null) {
        AppSnackBar.showWarning(context, 'Please select a category');
        return;
      }
      context.read<FeedbackBloc>().add(
        SubmitFeedbackEvent(
          subject: _subjectController.text.trim(),
          category: _selectedCategory!,
          question: _questionController.text.trim(),
          media: _uploadedMediaIds.where((id) => id.isNotEmpty).toList(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackBloc, FeedbackState>(
      listener: (context, state) {
        if (state is FeedbackError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is FeedbackSubmittedSuccess) {
          AppSnackBar.showSuccess(context, 'Feedback Submitted Successfully!');
        }
      },
      builder: (context, state) {
        final isLoading = state is FeedbackLoading;

        if (state is FeedbackSubmittedSuccess) {
          return Scaffold(
            backgroundColor: const Color(0xFFF8F9FA),
            appBar: SharedAppBar(
              title: const Text('Feedback'),
              isTransparent: true,
            ),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: AppColor.success.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColor.success.withValues(alpha: 0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Iconsax.verify,
                            color: AppColor.success,
                            size: 56,
                          ),
                        )
                        .animate()
                        .scale(duration: 600.ms, curve: Curves.elasticOut)
                        .then()
                        .shimmer(duration: 1000.ms),
                    const SizedBox(height: 30),
                    Text(
                          'Feedback Received',
                          style: AppTypography.headingMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColor.textHeading,
                          ),
                        )
                        .animate()
                        .fade(duration: 400.ms)
                        .slideY(begin: 0.3, end: 0),
                    const SizedBox(height: 16),
                    Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            state.message,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColor.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        )
                        .animate()
                        .fade(delay: 200.ms, duration: 400.ms)
                        .slideY(begin: 0.3, end: 0),
                    const SizedBox(height: 40),
                    PrimaryPillButton(
                      label: 'Back to Menu',
                      minWidth: 200,
                      onPressed: () => Navigator.pop(context),
                    ).animate().fade(delay: 400.ms, duration: 400.ms).scale(),
                  ],
                ),
              ),
            ),
          );
        }

        final List<FeedbackCategory> categories = (state is FeedbackFormReady)
            ? state.categories
            : (state is FeedbackError)
            ? state.categories
            : const <FeedbackCategory>[];

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: SharedAppBar(title: const Text('Submit Feedback')),
          body: Stack(
            children: [
              Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 8),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildTextField(
                                controller: _subjectController,
                                label: 'Subject',
                                hint: 'Enter the subject of your query',
                                enabled: !isLoading && !_isUploadingImage,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter a subject';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildCategoryDropdown(categories, isLoading),
                              const SizedBox(height: 20),
                              _buildTextArea(
                                controller: _questionController,
                                label: 'Question',
                                hint: 'Type your detailed question here...',
                                enabled: !isLoading && !_isUploadingImage,
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter your question';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildAttachmentButton(isLoading),
                              if (_attachments.isNotEmpty) ...[
                                const SizedBox(height: 16),
                                _buildAttachmentsList(),
                              ],
                              if (_isUploadingImage)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Row(
                                    children: [
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Uploading image...',
                                        style: AppTypography.caption.copyWith(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (_uploadedMediaIds.isNotEmpty &&
                                  !_isUploadingImage)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_uploadedMediaIds.where((id) => id.isNotEmpty).length} image(s) uploaded successfully',
                                        style: AppTypography.caption.copyWith(
                                          color: Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 36),
                              SizedBox(
                                width: double.infinity,
                                child: PrimaryPillButton(
                                  label: 'Submit Feedback',
                                  isLoading: isLoading,
                                  onPressed: (_isUploadingImage || isLoading)
                                      ? null
                                      : _handleSubmit,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (state is FeedbackInitial ||
                  (state is FeedbackLoading && categories.isEmpty))
                Container(
                  color: Colors.white.withValues(alpha: 0.8),
                  child: const Center(
                    child: CircularProgressIndicator(
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool enabled,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.inputLabel.copyWith(color: Colors.black87),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.inputHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade100),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: enabled ? Colors.white : Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildCategoryDropdown(
    List<FeedbackCategory> categories,
    bool isLoading,
  ) {
    final bool hasNoCategories = categories.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category',
          style: AppTypography.inputLabel.copyWith(color: Colors.black87),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          onChanged: isLoading || _isUploadingImage
              ? null
              : (String? newValue) {
                  setState(() {
                    _selectedCategory = newValue;
                  });
                },
          decoration: InputDecoration(
            hintText: hasNoCategories
                ? 'Loading categories...'
                : 'Select a category',
            hintStyle: AppTypography.inputHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade100),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            filled: true,
            fillColor: (isLoading || _isUploadingImage)
                ? Colors.grey.shade50
                : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            suffixIcon: const Icon(
              Icons.keyboard_arrow_down,
              color: AppColor.iconTertiary,
            ),
          ),
          items: categories.map((FeedbackCategory category) {
            return DropdownMenuItem<String>(
              value: category.id,
              child: Text(
                category.name,
                style: const TextStyle(color: Colors.black87),
              ),
            );
          }).toList(),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select a category';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool enabled,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.inputLabel.copyWith(color: Colors.black87),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: 6,
          enabled: enabled,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.inputHint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade100),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: enabled ? Colors.white : Colors.grey.shade50,
            contentPadding: const EdgeInsets.all(16),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _buildAttachmentButton(bool isLoading) {
    final bool isButtonDisabled = isLoading || _isUploadingImage;

    return InkWell(
      onTap: isButtonDisabled ? null : _handleAddAttachment,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isButtonDisabled ? Colors.grey.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isButtonDisabled
                    ? Colors.grey.shade200
                    : AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.attach_file,
                color: isButtonDisabled
                    ? Colors.grey.shade500
                    : AppColor.buttonbackgroundcolor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Add Attachment',
              style: AppTypography.bodyMedium.copyWith(
                color: isButtonDisabled ? Colors.grey.shade500 : Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColor.backgroundLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(
                Icons.chevron_right,
                color: AppColor.iconSecondary,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attachments',
          style: AppTypography.inputLabel.copyWith(color: Colors.black87),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(_attachments.length, (index) {
            return Stack(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(_attachments[index].path),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: -8,
                  right: -8,
                  child: IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    onPressed: () => _removeAttachment(index),
                  ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}
