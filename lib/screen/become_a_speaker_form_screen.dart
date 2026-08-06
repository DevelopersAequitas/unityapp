import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/screen/become_a_speaker_history_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

/// Become A Speaker Form Screen  
/// Submits to POST /api/v1/become-a-speaker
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
  final ImagePicker _picker = ImagePicker();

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

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _selectedImage = File(picked.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: ${e.toString()}'),
            backgroundColor: AppColor.error,
          ),
        );
      }
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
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

      final companyVal = _companyController.text.trim();
      final desigVal = _designationController.text.trim();
      final topicsVal = _topicExpertiseController.text.trim();

      String linkedinVal = _linkedinUrlController.text.trim();
      if (linkedinVal.isEmpty && mounted) {
        try {
          final profileState = context.read<ProfileBloc>().state;
          if (profileState is ProfileSuccess) {
            linkedinVal = profileState.profile.linkedinProfile ?? '';
          }
        } catch (_) {}
      }

      final body = {
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'city': _cityController.text.trim(),
        'company_name': companyVal,
        'company': companyVal,
        'designation': desigVal,
        'title': desigVal,
        'topics_to_speak_on': topicsVal,
        'topic_expertise': topicsVal,
        'linkedin_profile_url': linkedinVal.isNotEmpty ? linkedinVal : 'https://linkedin.com/in/user',
        'linkedin_url': linkedinVal.isNotEmpty ? linkedinVal : 'https://linkedin.com/in/user',
        'linkedin_profile': linkedinVal.isNotEmpty ? linkedinVal : 'https://linkedin.com/in/user',
        if (_briefBioController.text.trim().isNotEmpty)
          'brief_bio': _briefBioController.text.trim(),
      };

      final http.Response response;

      if (_selectedImage != null) {
        final uri = _apiService.getUri('/become-a-speaker');
        final request = http.MultipartRequest('POST', uri);
        request.headers['Authorization'] = 'Bearer $token';
        request.headers['Accept'] = 'application/json';

        body.forEach((key, value) {
          request.fields[key] = value.toString();
        });

        final stream = http.ByteStream(_selectedImage!.openRead());
        final length = await _selectedImage!.length();
        final multipartFile = http.MultipartFile(
          'image',
          stream,
          length,
          filename: _selectedImage!.path.split('/').last,
        );
        request.files.add(multipartFile);

        final streamed = await request.send();
        response = await http.Response.fromStream(streamed);
      } else {
        response = await _apiService.post(
          '/become-a-speaker',
          body: body,
          requiresAuth: true,
        );
      }

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final msg = data['message'] ?? 'Speaker application submitted successfully.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: AppColor.success,
          ),
        );
        Navigator.pop(context);
      } else {
        final data = jsonDecode(response.body);
        final msg = data['message'] ?? data['error'] ?? 'Failed to submit speaker application.';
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
          _companyController.text.trim().isNotEmpty ||
          _designationController.text.trim().isNotEmpty ||
          _topicExpertiseController.text.trim().isNotEmpty ||
          _briefBioController.text.trim().isNotEmpty,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          backgroundColor: AppColor.background,
          elevation: 0,
          titleText: 'Become a Speaker',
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
                              hint: 'e.g. Brown',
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
                        hint: 'robert.brown@speakers.com',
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
                        hint: '+919876543213',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter phone number'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _cityController,
                        label: 'City *',
                        hint: 'e.g. Bengaluru',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter city'
                            : null,
                      ),
                    ],
                  ),
                ),
                _sectionCard(
                  title: 'Speaker Photo (Optional)',
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => _showImageSourceDialog(),
                        child: Container(
                          height: 140,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: _selectedImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Stack(
                                    children: [
                                      Image.file(
                                        _selectedImage!,
                                        width: double.infinity,
                                        height: 140,
                                        fit: BoxFit.cover,
                                      ),
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: CircleAvatar(
                                          radius: 16,
                                          backgroundColor: Colors.black54,
                                          child: IconButton(
                                            padding: EdgeInsets.zero,
                                            icon: const Icon(Icons.close,
                                                size: 16, color: Colors.white),
                                            onPressed: () {
                                              setState(() {
                                                _selectedImage = null;
                                              });
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 36,
                                      color: AppColor.primary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Upload Speaker Headshot / Photo',
                                      style: AppTypography.bodySmall.bold
                                          .withColor(AppColor.textPrimary),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Tap to select from Gallery or Camera',
                                      style: AppTypography.caption
                                          .withColor(AppColor.textSecondary),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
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
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter company name'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _designationController,
                        label: 'Designation / Title *',
                        hint: 'e.g. Chief Innovation Officer',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter designation'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _topicExpertiseController,
                        label: 'Topics to Speak On *',
                        hint: 'e.g. Artificial Intelligence, Leadership, Tech Innovations',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter topics to speak on'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _linkedinUrlController,
                        label: 'LinkedIn Profile URL *',
                        hint: 'https://linkedin.com/in/johndoe',
                        keyboardType: TextInputType.url,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter LinkedIn profile URL'
                            : null,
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
    int maxLines = 1,
    String? Function(String?)? validator,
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
          maxLines: maxLines,
          validator: validator,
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
