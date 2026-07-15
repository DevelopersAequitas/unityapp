import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image_picker/image_picker.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/support/presentation/bloc/submit_ticket_cubit.dart';
import 'package:unity/features/support/presentation/screens/ticket_history_screen.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/support_service.dart';

class SubmitTicketScreen extends StatefulWidget {
  final String? initialSubject;
  final String? initialDescription;
  final String? preSelectedScreenshotPath;
  final String? screenName;

  const SubmitTicketScreen({
    super.key,
    this.initialSubject,
    this.initialDescription,
    this.preSelectedScreenshotPath,
    this.screenName,
  });

  @override
  State<SubmitTicketScreen> createState() => _SubmitTicketScreenState();
}

class _SubmitTicketScreenState extends State<SubmitTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _subjectController = TextEditingController();
  final _descController = TextEditingController();

  String? _selectedCategory;
  final List<String> _categories = [
    'Technical Issue',
    'Billing & Payments',
    'Profile & Membership',
    'Report a User/Content',
    'Feature Request / Suggestion',
    'Other',
  ];

  final ImagePicker _imagePicker = ImagePicker();
  final List<XFile> _attachments = [];
  final List<String> _uploadedMediaIds = [];
  bool _isUploadingImage = false;
  final ProfileService _profileService = ProfileService();

  late final SubmitTicketCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = SubmitTicketCubit(SupportService());
    _prefillFromProfile();
    if (widget.initialSubject != null) {
      if (_categories.contains(widget.initialSubject)) {
        _selectedCategory = widget.initialSubject;
      } else {
        _selectedCategory = 'Other';
        _subjectController.text = widget.initialSubject!;
      }
    }
    if (widget.initialDescription != null) {
      _descController.text = widget.initialDescription!;
    }
    if (widget.preSelectedScreenshotPath != null) {
      final file = File(widget.preSelectedScreenshotPath!);
      if (file.existsSync()) {
        final xFile = XFile(file.path);
        _attachments.add(xFile);
        _uploadPreSelectedScreenshot(file);
      }
    }
  }

  Future<void> _uploadPreSelectedScreenshot(File file) async {
    setState(() {
      _isUploadingImage = true;
    });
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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Screenshot Uploaded Successfully')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                uploadResult['message'] ?? 'Failed To Upload Screenshot',
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error Uploading Screenshot: ${e.toString()}')),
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

  Future<void> _prefillFromProfile() async {
    try {
      final res = await _profileService.getProfile();
      if (!mounted) return;
      if (res['success'] == true && res['data'] is Map<String, dynamic>) {
        final data = res['data'] as Map<String, dynamic>;
        String name = '';
        if (data['display_name'] != null &&
            data['display_name'].toString().trim().isNotEmpty) {
          name = data['display_name'].toString().trim();
        } else {
          final first = data['first_name']?.toString() ?? '';
          final last = data['last_name']?.toString() ?? '';
          name = ('$first $last').trim();
        }

        final email = data['email']?.toString() ?? '';

        setState(() {
          if (name.isNotEmpty) _nameController.text = name;
          if (email.isNotEmpty) _emailController.text = email;
        });
      }
    } catch (_) {
      // ignore errors; leave fields empty
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _descController.dispose();
    _cubit.close();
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('File Size Exceeds 10MB Limit')),
            );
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
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Image Uploaded Successfully')),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    uploadResult['message'] ?? 'Failed To Upload Image',
                  ),
                ),
              );
            }
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error Uploading Image: ${e.toString()}')),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error Picking Image: ${e.toString()}')),
        );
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

  void _onSubmit() {
    if (!_formKey.currentState!.validate()) return;

    final category = _selectedCategory ?? 'Other';
    final details = _subjectController.text.trim();
    final subject = details.isNotEmpty ? '$category - $details' : category;

    final payload = {
      'contact_name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'subject': subject,
      'description': _descController.text.trim(),
      if (_uploadedMediaIds.isNotEmpty && _uploadedMediaIds.first.isNotEmpty) ...{
        'media_file_id': _uploadedMediaIds.first,
        'media_type': 'image',
      }
    };

    _cubit.submit(payload);
  }

  InputDecoration _fieldDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: const Color(0xFFF5F7FA),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColor.borderLight),
    ),
  );

  Widget _buildAttachmentSection(bool isLoading) {
    final bool isButtonDisabled = isLoading || _isUploadingImage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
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
                    color: isButtonDisabled
                        ? Colors.grey.shade500
                        : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
              ],
            ),
          ),
        ),
        if (_attachments.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Attachments',
            style: AppTypography.body.copyWith(fontWeight: FontWeight.bold),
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
        if (_isUploadingImage)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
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
        if (_uploadedMediaIds.isNotEmpty && !_isUploadingImage)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 16),
                const SizedBox(width: 8),
                Text(
                  '${_uploadedMediaIds.where((id) => id.isNotEmpty).length} image(s) uploaded successfully',
                  style: AppTypography.caption.copyWith(color: Colors.green),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          backgroundColor: AppColor.background,
          titleText: 'Submit a ticket',
          centerTitle: true,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Iconsax.clock, color: Colors.black87),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TicketHistoryScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        body: BlocConsumer<SubmitTicketCubit, SubmitTicketState>(
          listener: (context, state) {
            if (state is SubmitTicketSuccess) {
              // clear form and attachments
              _subjectController.clear();
              _descController.clear();
              setState(() {
                _selectedCategory = null;
                _attachments.clear();
                _uploadedMediaIds.clear();
              });
            } else if (state is SubmitTicketError) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.message)));
            }
          },
          builder: (context, state) {
            if (state is SubmitTicketSuccess) {
              final successMsg = state.data['message']?.toString() ??
                  'Thank you for your ticket. Our team will review it and get back to you soon.';
              return Center(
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
                        'Ticket Submitted',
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
                          successMsg,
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
                      ElevatedButton(
                        onPressed: () {
                          _cubit.reset();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text('Back to Menu', style: AppTypography.button),
                      ).animate().fade(delay: 400.ms, duration: 400.ms).scale(),
                    ],
                  ),
                ),
              );
            }

            final isLoading = state is SubmitTicketLoading;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text('Request Information', style: AppTypography.title),
                    const SizedBox(height: 16),

                    // Contact Name
                    Text('Contact Name *', style: AppTypography.body),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      decoration: _fieldDecoration(''),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter contact name'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Email
                    Text('Email *', style: AppTypography.body),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _fieldDecoration(''),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter email';
                        if (!RegExp(
                          r"^[^@\s]+@[^@\s]+\.[^@\s]+",
                        ).hasMatch(v.trim())) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Subject Category (Required Dropdown)
                    Text('Category *', style: AppTypography.body),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: _fieldDecoration('Select Category'),
                      items: _categories.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat,
                          child: Text(cat, style: AppTypography.bodyMedium),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedCategory = val;
                        });
                      },
                      validator: (v) => v == null ? 'Please select a category' : null,
                    ),
                    const SizedBox(height: 16),

                    // Subject Details (Optional Free-text)
                    Text('Subject Details (Optional)', style: AppTypography.body),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _subjectController,
                      decoration: _fieldDecoration('Enter details/subject line'),
                    ),
                    const SizedBox(height: 16),

                    // Description
                    Text('Description', style: AppTypography.body),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _descController,
                      decoration: _fieldDecoration(''),
                      maxLines: 8,
                    ),
                    const SizedBox(height: 20),

                    // Attachments Section
                    _buildAttachmentSection(isLoading),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: (isLoading || _isUploadingImage)
                            ? null
                            : _onSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text('Submit', style: AppTypography.button),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
