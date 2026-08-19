import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/member_selection_bottom_sheet.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import '../bloc/testimonial_bloc.dart';
import '../bloc/testimonial_event.dart';
import '../bloc/testimonial_state.dart';

class TestimonialFormScreen extends StatefulWidget {
  final String? toUserId;
  final String? referralId;

  const TestimonialFormScreen({
    super.key,
    this.toUserId,
    this.referralId,
  });

  @override
  State<TestimonialFormScreen> createState() => _TestimonialFormScreenState();
}

class _TestimonialFormScreenState extends State<TestimonialFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _testimonialController = TextEditingController();
  final _memberSearchController = TextEditingController();

  String? _selectedToUserId;
  String? _selectedMemberName;
  List<Map<String, dynamic>> _members = MembersCacheService.instance.cachedMembers;

  final ImagePicker _imagePicker = ImagePicker();
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    _selectedToUserId = widget.toUserId;
    context.read<TestimonialBloc>().add(const ResetTestimonialFormEvent());
    _loadMembers();
    FirebaseAnalyticsService.logScreenView(screenName: 'TestimonialFormScreen');
  }

  @override
  void dispose() {
    _testimonialController.dispose();
    _memberSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      _members = await MembersCacheService.instance.getMembers();
      if (mounted) {
        setState(() {
          if (_selectedToUserId != null) {
            final match = _members.firstWhere(
              (m) => m['id']?.toString() == _selectedToUserId,
              orElse: () => {},
            );
            if (match.isNotEmpty) {
              final user = match['user'] is Map ? match['user'] as Map<String, dynamic> : null;
              _selectedMemberName = (user?['name'] ??
                      user?['display_name'] ??
                      match['name'] ??
                      match['display_name'] ??
                      '')
                  .toString();
              _memberSearchController.text = _selectedMemberName ?? '';
            }
          }
        });
      }
    } catch (_) {}
  }

  void _showMemberSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: _memberSearchController.text,
        onSelect: (selectedMember) {
          setState(() {
            _selectedToUserId = selectedMember['id']?.toString();
            final user = selectedMember['user'] is Map
                ? selectedMember['user'] as Map<String, dynamic>
                : null;
            _selectedMemberName = (user?['name'] ??
                    user?['display_name'] ??
                    selectedMember['name'] ??
                    selectedMember['display_name'] ??
                    '')
                .toString();
            _memberSearchController.text = _selectedMemberName ?? '';
          });
        },
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(source: source, imageQuality: 85);
      if (image != null) {
        final file = File(image.path);
        final size = await file.length();
        if (size > 10 * 1024 * 1024) {
          if (mounted) AppSnackBar.showError(context, 'File Size Exceeds 10MB Limit');
          return;
        }
        setState(() => _pickedImage = file);
        if (mounted) {
          context.read<TestimonialBloc>().add(UploadTestimonialMediaEvent(file));
        }
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Error Picking Image: ${e.toString()}');
    }
  }

  void _showImageSourceSheet() {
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
                leading: Icon(Icons.photo_library, color: AppColor.buttonbackgroundcolor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(Icons.camera_alt, color: AppColor.buttonbackgroundcolor),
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

  void _onSubmit(String? uploadedMediaId) {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedToUserId == null) {
      AppSnackBar.showError(context, 'Please select a peer for Thank You To');
      return;
    }

    FirebaseAnalyticsService.logButtonPress(
      buttonId: 'submit_testimonial',
      screenName: 'TestimonialFormScreen',
    );

    context.read<TestimonialBloc>().add(
      SubmitTestimonialEvent(
        toUserId: _selectedToUserId!,
        content: _testimonialController.text.trim(),
        mediaId: uploadedMediaId,
        referralId: widget.referralId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TestimonialBloc, TestimonialState>(
      listenWhen: (previous, current) =>
          !previous.submissionSuccess && current.submissionSuccess,
      listener: (context, state) {
        if (state.submissionSuccess) {
          context.read<TestimonialBloc>().add(const ResetTestimonialFormEvent());
          FirebaseAnalyticsService.logEvent(
            name: 'submit_testimonial_success',
            parameters: {'to_user_id': _selectedToUserId ?? ''},
          );
          context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
          context.read<ProfileBloc>().add(
            const LoadProfileEvent(isOwnProfile: true),
          );
          AppSnackBar.showSuccess(context, state.successMessage ?? 'Testimonial submitted successfully!');
          CoinNotificationDialog.show(
            context,
            coinsEarned: 5000,
            message: AppEnvironment.product == Product.fampreneur
                ? 'Fem Coins for Testimonial'
                : (AppEnvironment.product == Product.greenpreneur
                    ? 'Greenpreneur Coins for Testimonial'
                    : 'Peers Global Coins for Testimonial'),
            activityName: 'Write a Testimonial',
            impactEarned: 5,
            transactionId: 'testimonial_${DateTime.now().millisecondsSinceEpoch}',
            isManual: true,
          ).then((_) {
            if (context.mounted) {
              Navigator.pop(context, true);
            }
          });
        } else if (state.error != null) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () => _testimonialController.text.trim().isNotEmpty ||
            _memberSearchController.text.trim().isNotEmpty ||
            _selectedToUserId != null ||
            _pickedImage != null,
        child: Scaffold(
          backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(title: const Text('Write a Testimonial')),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('Thank You To'),
                const SizedBox(height: 8),
                _buildMemberSearchField(),
                const SizedBox(height: 16),
                _buildTextArea(
                  controller: _testimonialController,
                  label: 'Your Testimonial',
                  hint: 'Example: "Amitabh helped me close 2 big deals by…"',
                ),
                const SizedBox(height: 16),
                _buildLabel('Add Media (Optional)'),
                const SizedBox(height: 8),
                _buildAttachmentSection(),
                const SizedBox(height: 24),
                BlocBuilder<TestimonialBloc, TestimonialState>(
                  builder: (context, state) => SizedBox(
                    width: double.infinity,
                    child: PrimaryPillButton(
                      label: 'Submit Testimonial',
                      onPressed: (state.isSubmitting || state.isUploadingMedia)
                          ? null
                          : () => _onSubmit(state.uploadedMediaId),
                      isLoading: state.isSubmitting,
                      backgroundColor: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildLabel(String title) => Text(title, style: AppTypography.label);

  Widget _buildMemberSearchField() {
    final selectedMember = _members.firstWhere(
      (m) => m['id']?.toString() == _selectedToUserId,
      orElse: () => {},
    );
    final user = selectedMember['user'] is Map ? selectedMember['user'] as Map<String, dynamic> : null;
    final photo = (user?['profile_photo_url'] ?? selectedMember['profile_photo_url'] ?? '').toString();
    final company = (user?['company_name'] ?? selectedMember['company_name'] ?? '').toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _memberSearchController,
          readOnly: true,
          onTap: _showMemberSelectionSheet,
          decoration: InputDecoration(
            hintText: 'Select A Peer To Thank...',
            hintStyle: AppTypography.inputHint,
            prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
            suffixIcon: _selectedToUserId != null
                ? IconButton(
                    icon: Icon(Icons.close, color: AppColor.iconSecondary),
                    onPressed: () => setState(() {
                      _selectedToUserId = null;
                      _selectedMemberName = null;
                      _memberSearchController.clear();
                    }),
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColor.borderLight)),
          ),
          validator: (v) => _selectedToUserId == null ? 'Please select a peer' : null,
        ),
        if (_selectedToUserId != null && _selectedMemberName != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                AppAvatarSizes.createWithFallback(
                  imageUrl: photo.isEmpty ? null : photo,
                  userName: _selectedMemberName,
                  size: AppAvatarSizes.medium,
                  backgroundColor: AppColor.primary,
                  initialsTextColor: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_selectedMemberName!.toUpperCase(), style: TextStyle(color: AppColor.textPrimary, fontSize: 16, fontWeight: FontWeight.w500)),
                      if (company.isNotEmpty) Text(company, style: TextStyle(color: AppColor.textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Icon(Icons.check_circle, color: AppColor.buttonbackgroundcolor, size: 20),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabel(label),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        maxLines: 6,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(16),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColor.borderLight)),
        ),
        validator: (v) => v == null || v.isEmpty ? 'Please enter testimonial content' : null,
      ),
    ],
  );

  Widget _buildAttachmentSection() {
    return BlocBuilder<TestimonialBloc, TestimonialState>(
      builder: (context, state) {
        final bool isButtonDisabled = state.isSubmitting || state.isUploadingMedia;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: isButtonDisabled ? null : _showImageSourceSheet,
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
                        color: isButtonDisabled ? Colors.grey.shade200 : AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.attach_file, color: isButtonDisabled ? Colors.grey.shade500 : AppColor.buttonbackgroundcolor, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Add Media / Photo',
                      style: AppTypography.bodyMedium.copyWith(color: isButtonDisabled ? Colors.grey.shade500 : Colors.black87, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                  ],
                ),
              ),
            ),
            if (_pickedImage != null) ...[
              const SizedBox(height: 16),
              Stack(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(_pickedImage!, fit: BoxFit.cover)),
                  ),
                  Positioned(
                    top: -4,
                    right: -4,
                    child: IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                        child: const Icon(Icons.close, color: Colors.white, size: 14),
                      ),
                      onPressed: () {
                        setState(() => _pickedImage = null);
                        context.read<TestimonialBloc>().add(const ResetTestimonialFormEvent());
                      },
                    ),
                  ),
                ],
              ),
            ],
            if (state.isUploadingMedia)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 8),
                    Text('Uploading media...', style: AppTypography.caption.copyWith(color: Colors.grey.shade600)),
                  ],
                ),
              ),
            if (state.uploadedMediaId != null && _pickedImage != null && !state.isUploadingMedia)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 16),
                    const SizedBox(width: 8),
                    Text('Media uploaded successfully', style: AppTypography.caption.copyWith(color: Colors.green)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
