import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/features/highlights/presentation/screens/partner_with_us_history_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

class PartnerWithUsScreen extends StatefulWidget {
  final ProfileEntity? profile;
  const PartnerWithUsScreen({super.key, this.profile});

  @override
  State<PartnerWithUsScreen> createState() => _PartnerWithUsScreenState();
}

class _PartnerWithUsScreenState extends State<PartnerWithUsScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // Form Fields
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _cityController = TextEditingController();
  final _brandController = TextEditingController();
  final _websiteController = TextEditingController();
  final _industryController = TextEditingController();
  final _aboutBusinessController = TextEditingController();
  final _partnershipGoalController = TextEditingController();
  final _whyPartnerController = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  void _prefillFromProfile() {
    ProfileEntity? profile = widget.profile;
    if (profile == null) {
      try {
        final profileState = context.read<ProfileBloc>().state;
        if (profileState is ProfileSuccess) {
          profile = profileState.profile;
        }
      } catch (_) {}
    }

    if (profile != null) {
      _firstNameController.text = profile.firstName ?? 
          (profile.fullName.isNotEmpty ? profile.fullName.split(' ').first : '');
      final names = profile.fullName.split(' ');
      _lastNameController.text = profile.lastName ?? 
          (names.length > 1 ? names.sublist(1).join(' ') : '');
      _emailController.text = profile.email ?? '';
      _mobileController.text = profile.phone ?? '';
      _cityController.text = profile.city ?? '';
      _brandController.text = profile.companyName ?? '';
      _websiteController.text = profile.businessWebsite ?? profile.website ?? '';
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _cityController.dispose();
    _brandController.dispose();
    _websiteController.dispose();
    _industryController.dispose();
    _aboutBusinessController.dispose();
    _partnershipGoalController.dispose();
    _whyPartnerController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Please sign in to submit this form.'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final body = <String, dynamic>{
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'mobile_number': _mobileController.text.trim(),
        'email_id': _emailController.text.trim(),
        'city': _cityController.text.trim(),
        'brand_or_company_name': _brandController.text.trim(),
        'website_or_social_media_link': _websiteController.text.trim(),
        'industry': _industryController.text.trim(),
        'about_your_business': _aboutBusinessController.text.trim(),
        'partnership_goal': _partnershipGoalController.text.trim(),
        'why_partner_with_peers_global': _whyPartnerController.text.trim(),
      };

      final response = await _apiService.post(
        '/partner-with-us',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201 || data['status'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Partner with us form submitted successfully.'),
            backgroundColor: AppColor.success,
          ),
        );
        Navigator.pop(context);
      } else {
        final msg = data['message'] ?? data['error'] ?? 'Failed to submit form.';
        setState(() {
          _errorMessage = msg;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _hasUnsavedChanges() {
    return _firstNameController.text.trim().isNotEmpty ||
        _lastNameController.text.trim().isNotEmpty ||
        _mobileController.text.trim().isNotEmpty ||
        _emailController.text.trim().isNotEmpty ||
        _cityController.text.trim().isNotEmpty ||
        _brandController.text.trim().isNotEmpty ||
        _websiteController.text.trim().isNotEmpty ||
        _industryController.text.trim().isNotEmpty ||
        _aboutBusinessController.text.trim().isNotEmpty ||
        _partnershipGoalController.text.trim().isNotEmpty ||
        _whyPartnerController.text.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: _hasUnsavedChanges,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: const Text('Partner With Us'),
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'Partnership History',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const PartnerWithUsHistoryScreen(),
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColor.error.withAlpha(26),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColor.error),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: AppTypography.body.withColor(AppColor.error),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                
                _sectionCard(
                  title: 'Personal Information',
                  child: Column(
                    children: [
                      _input(
                        controller: _firstNameController,
                        label: 'First Name *',
                        hint: 'e.g. John',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter first name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _lastNameController,
                        label: 'Last Name *',
                        hint: 'e.g. Doe',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter last name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _emailController,
                        label: 'Email ID *',
                        hint: 'e.g. john.doe@example.com',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter email ID';
                          }
                          final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                          if (!emailRegex.hasMatch(v.trim())) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _mobileController,
                        label: 'Mobile Number *',
                        hint: 'e.g. +1234567890',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter mobile number'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _cityController,
                        label: 'City *',
                        hint: 'e.g. Mumbai',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter city'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Business Details',
                  child: Column(
                    children: [
                      _input(
                        controller: _brandController,
                        label: 'Brand or Company Name *',
                        hint: 'e.g. Acme Technologies Ltd.',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter company name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _websiteController,
                        label: 'Website or Social Media Link *',
                        hint: 'e.g. https://www.acmetech.com',
                        keyboardType: TextInputType.url,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter website or social media link'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _industryController,
                        label: 'Industry *',
                        hint: 'e.g. Software & Technology',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter industry'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Partnership Goals',
                  child: Column(
                    children: [
                      _input(
                        controller: _aboutBusinessController,
                        label: 'About Your Business *',
                        hint: 'Briefly describe your business',
                        maxLines: 3,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please describe your business'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _partnershipGoalController,
                        label: 'Partnership Goal *',
                        hint: 'What do you hope to achieve?',
                        maxLines: 3,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please state your partnership goal'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _whyPartnerController,
                        label: 'Why Partner with Peers Global? *',
                        hint: 'What makes this partnership a good fit?',
                        maxLines: 3,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Please share why you want to partner with us'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColor.primary.withAlpha(153),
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
                        : Text(
                            'Submit Partnership Interest',
                            style: AppTypography.body.semiBold.withColor(Colors.white),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.body.withColor(AppColor.inputPlaceholder),
      filled: true,
      fillColor: AppColor.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColor.inputBorderFocused,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.error),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.inputLabel),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: _decoration(hint: hint),
          validator: validator,
        ),
      ],
    );
  }
}
