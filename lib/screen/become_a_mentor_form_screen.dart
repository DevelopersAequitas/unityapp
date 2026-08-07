import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/screen/become_a_mentor_history_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

/// Become A Mentor Form Screen
/// Submits to POST /api/v1/become-a-mentor
class BecomeAMentorFormScreen extends StatefulWidget {
  const BecomeAMentorFormScreen({super.key});

  @override
  State<BecomeAMentorFormScreen> createState() =>
      _BecomeAMentorFormScreenState();
}

class _BecomeAMentorFormScreenState extends State<BecomeAMentorFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _linkedinProfileController = TextEditingController();

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _prefillFromProfile();
      }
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
        if (p.linkedinProfile != null && p.linkedinProfile!.isNotEmpty) {
          _linkedinProfileController.text = p.linkedinProfile!;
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
    _linkedinProfileController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please sign in to submit this application.'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final body = {
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _cityController.text.trim(),
        'linkedin_profile': _linkedinProfileController.text.trim(),
      };

      final response = await _apiService.post(
        '/become-a-mentor',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final msg = data['message'] ?? 'Mentor application submitted successfully.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColor.success,
          ),
        );
        Navigator.pop(context);
      } else {
        final data = jsonDecode(response.body);
        final msg = data['message'] ?? data['error'] ?? 'Failed to submit mentor application.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColor.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColor.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _firstNameController.text.trim().isNotEmpty ||
          _lastNameController.text.trim().isNotEmpty ||
          _emailController.text.trim().isNotEmpty ||
          _phoneController.text.trim().isNotEmpty ||
          _cityController.text.trim().isNotEmpty ||
          _linkedinProfileController.text.trim().isNotEmpty,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          backgroundColor: AppColor.background,
          elevation: 0,
          titleText: 'Become a Mentor',
          actions: [
            IconButton(
              icon: Icon(
                Icons.history_rounded,
                color: AppColor.textPrimary,
                size: 22,
              ),
              tooltip: 'Past Submissions',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BecomeAMentorHistoryScreen(),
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
                  title: 'Mentor Application',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _firstNameController,
                              label: 'First Name *',
                              hint: 'e.g. John',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Enter first name'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildTextField(
                              controller: _lastNameController,
                              label: 'Last Name *',
                              hint: 'e.g. Doe',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Enter last name'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _emailController,
                        label: 'Email Address *',
                        hint: 'john.doe@example.com',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter email';
                          if (!v.contains('@') || !v.contains('.')) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _phoneController,
                        label: 'Phone Number *',
                        hint: '+919876543210',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter phone number'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _cityController,
                        label: 'City *',
                        hint: 'e.g. Ahmedabad',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter city'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _linkedinProfileController,
                        label: 'LinkedIn Profile URL *',
                        hint: 'https://www.linkedin.com/in/johndoe',
                        keyboardType: TextInputType.url,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter LinkedIn profile URL'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Submit Application',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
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
          Text(
            title,
            style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
          ),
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
    String? Function(String?)? validator,
    void Function(String)? onFieldSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.bold.withColor(AppColor.textPrimary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          onFieldSubmitted: onFieldSubmitted,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle:
                AppTypography.body.withColor(AppColor.textSecondary.withValues(alpha: 0.6)),
            filled: true,
            fillColor: Colors.grey.shade50,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColor.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColor.error),
            ),
          ),
        ),
      ],
    );
  }
}

