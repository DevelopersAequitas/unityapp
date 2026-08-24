import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import '../../domain/entities/speaker_submission.dart';
import '../bloc/speaker_bloc.dart';
import '../bloc/speaker_event.dart';
import '../bloc/speaker_state.dart';
import '../widgets/speaker_photo_picker.dart';
import 'become_a_speaker_history_screen.dart';

class BecomeASpeakerFormScreen extends StatefulWidget {
  const BecomeASpeakerFormScreen({super.key});

  @override
  State<BecomeASpeakerFormScreen> createState() =>
      _BecomeASpeakerFormScreenState();
}

class _BecomeASpeakerFormScreenState extends State<BecomeASpeakerFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _companyController = TextEditingController();
  final _designationController = TextEditingController();
  final _topicExpertiseController = TextEditingController();
  final _briefBioController = TextEditingController();
  final _linkedinUrlController = TextEditingController();

  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    context.read<SpeakerBloc>().add(const ResetSpeakerFormEvent());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _prefillFromProfile();
    });
  }

  void _prefillFromProfile() {
    try {
      final profileState = context.read<ProfileBloc>().state;
      if (profileState is ProfileSuccess) {
        final p = profileState.profile;
        if (p.firstName != null && p.firstName!.isNotEmpty) {
          _firstNameController.text = p.firstName!;
        } else if (p.fullName.isNotEmpty) {
          final parts = p.fullName.trim().split(' ');
          _firstNameController.text = parts.first;
          if (parts.length > 1) {
            _lastNameController.text = parts.sublist(1).join(' ');
          }
        }
        if (p.lastName != null && p.lastName!.isNotEmpty) {
          _lastNameController.text = p.lastName!;
        }
        if (p.email != null && p.email!.isNotEmpty) {
          _emailController.text = p.email!;
        }
        if (p.phone != null && p.phone!.isNotEmpty) {
          _phoneController.text = p.phone!;
        }
        if (p.city != null && p.city!.isNotEmpty) {
          _cityController.text = p.city!;
        } else if (p.businessCity != null && p.businessCity!.isNotEmpty) {
          _cityController.text = p.businessCity!;
        }
        if (p.companyName != null && p.companyName!.isNotEmpty) {
          _companyController.text = p.companyName!;
        }
        if (p.designation != null && p.designation!.isNotEmpty) {
          _designationController.text = p.designation!;
        }
        if (p.bio.isNotEmpty) {
          _briefBioController.text = p.bio;
        }
        if (p.linkedinProfile != null && p.linkedinProfile!.isNotEmpty) {
          _linkedinUrlController.text = p.linkedinProfile!;
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _companyController.dispose();
    _designationController.dispose();
    _topicExpertiseController.dispose();
    _briefBioController.dispose();
    _linkedinUrlController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    String linkedinVal = _linkedinUrlController.text.trim();
    if (linkedinVal.isEmpty && mounted) {
      try {
        final profileState = context.read<ProfileBloc>().state;
        if (profileState is ProfileSuccess) {
          linkedinVal = profileState.profile.linkedinProfile ?? '';
        }
      } catch (_) {}
    }

    final submission = SpeakerSubmission(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      city: _cityController.text.trim(),
      company: _companyController.text.trim(),
      designation: _designationController.text.trim(),
      topicExpertise: _topicExpertiseController.text.trim(),
      linkedinProfile: linkedinVal.isNotEmpty ? linkedinVal : 'https://linkedin.com/in/user',
      briefBio: _briefBioController.text.trim().isNotEmpty ? _briefBioController.text.trim() : null,
    );

    context.read<SpeakerBloc>().add(
          SubmitSpeakerApplicationEvent(
            submission: submission,
            imageFile: _selectedImage,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SpeakerBloc, SpeakerState>(
      listenWhen: (prev, current) =>
          prev.isSubmitting != current.isSubmitting ||
          prev.submissionSuccess != current.submissionSuccess ||
          prev.error != current.error,
      listener: (context, state) {
        if (state.submissionSuccess) {
          AppSnackBar.showSuccess(
            context,
            state.successMessage ?? 'Speaker application submitted successfully.',
          );
          Navigator.pop(context, true);
        } else if (state.error != null) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () =>
            _firstNameController.text.trim().isNotEmpty ||
            _lastNameController.text.trim().isNotEmpty ||
            _emailController.text.trim().isNotEmpty ||
            _phoneController.text.trim().isNotEmpty ||
            _cityController.text.trim().isNotEmpty ||
            _companyController.text.trim().isNotEmpty ||
            _designationController.text.trim().isNotEmpty ||
            _topicExpertiseController.text.trim().isNotEmpty ||
            _briefBioController.text.trim().isNotEmpty ||
            _selectedImage != null,
        child: Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(
            backgroundColor: AppColor.background,
            elevation: 0,
            titleText: 'Become a Speaker',
            actions: [
              IconButton(
                icon: Icon(Icons.history_rounded, color: AppColor.textPrimary, size: 22),
                tooltip: 'Past Submissions',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BecomeASpeakerHistoryScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionCard(
                    title: 'Personal Information',
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                controller: _firstNameController,
                                label: 'First Name *',
                                hint: 'e.g. Robert',
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter first name' : null,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildTextField(
                                controller: _lastNameController,
                                label: 'Last Name *',
                                hint: 'e.g. Brown',
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter last name' : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _emailController,
                          label: 'Email Address *',
                          hint: 'robert.brown@speakers.com',
                          keyboardType: TextInputType.emailAddress,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Enter email';
                            if (!v.contains('@') || !v.contains('.')) return 'Enter a valid email';
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _phoneController,
                          label: 'Phone Number *',
                          hint: '+919876543213',
                          keyboardType: TextInputType.phone,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter phone number' : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _cityController,
                          label: 'City *',
                          hint: 'e.g. Bengaluru',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter city' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _sectionCard(
                    title: 'Speaker Photo (Optional)',
                    child: SpeakerPhotoPicker(
                      selectedImage: _selectedImage,
                      onImageSelected: (img) => setState(() => _selectedImage = img),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _sectionCard(
                    title: 'Professional & Speaker Profile',
                    child: Column(
                      children: [
                        _buildTextField(
                          controller: _companyController,
                          label: 'Company Name *',
                          hint: 'e.g. Global Tech Keynotes',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter company name' : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _designationController,
                          label: 'Designation / Title *',
                          hint: 'e.g. Chief Innovation Officer',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter designation' : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _topicExpertiseController,
                          label: 'Topics to Speak On *',
                          hint: 'e.g. Artificial Intelligence, Leadership, Tech Innovations',
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter topics to speak on' : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _linkedinUrlController,
                          label: 'LinkedIn Profile URL *',
                          hint: 'https://linkedin.com/in/johndoe',
                          keyboardType: TextInputType.url,
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter LinkedIn profile URL' : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          controller: _briefBioController,
                          label: 'Brief Bio',
                          hint: 'e.g. 15+ years delivering keynote speeches across APAC & EMEA.',
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  BlocBuilder<SpeakerBloc, SpeakerState>(
                    builder: (context, state) => SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Submit Application',
                        onPressed: state.isSubmitting ? null : _handleSubmit,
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

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.headingMedium.withColor(AppColor.textPrimary)),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySmall.bold.withColor(AppColor.textPrimary)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.body.withColor(AppColor.textSecondary.withValues(alpha: 0.6)),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: AppColor.buttonbackgroundcolor, width: 1.5)),
            errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColor.error)),
          ),
        ),
      ],
    );
  }
}
