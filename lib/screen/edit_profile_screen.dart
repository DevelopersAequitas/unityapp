import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/custom_button.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/models/profile_model.dart';
import 'package:intl/intl.dart';

/// EditProfileScreen - Form to edit user profile
/// 
/// This screen allows users to edit all profile fields:
/// - Profile Picture
/// - First Name, Last Name
/// - Company Name, Designation
/// - About
/// - Gender
/// - Date of Birth
/// - Experience Years
/// - Experience Summary
/// - City
/// - Skills
/// - Interests
/// - Social Links (LinkedIn, Facebook, Instagram, Website)
class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ProfileService _profileService = ProfileService();
  final AuthStorage _authStorage = AuthStorage();
  
  // Controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _designationController = TextEditingController();
  final _aboutController = TextEditingController();
  final _experienceSummaryController = TextEditingController();
  final _experienceYearsController = TextEditingController();
  final _cityController = TextEditingController();
  final _linkedinController = TextEditingController();
  final _facebookController = TextEditingController();
  final _instagramController = TextEditingController();
  final _websiteController = TextEditingController();
  final _skillController = TextEditingController();
  final _interestController = TextEditingController();

  // State
  String? _selectedGender;
  DateTime? _selectedDate;
  final List<String> _skills = [];
  final List<String> _interests = [];
  bool _isLoading = false;
  String? _profilePhotoId; // Store profile photo ID after upload
  File? _selectedProfileImage;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    // Initialize with existing profile data first
    _loadInitialData();
    // Then fetch fresh data from API
    _fetchProfileData();
  }

  void _loadInitialData() {
    // Initialize with existing profile data as fallback
    _firstNameController.text = widget.profile.firstName ?? '';
    _lastNameController.text = widget.profile.lastName ?? '';
    _companyNameController.text = widget.profile.companyName ?? '';
    _designationController.text = widget.profile.designation ?? '';
    _aboutController.text = widget.profile.about ?? widget.profile.bio;
    _experienceSummaryController.text = widget.profile.experienceSummary ?? '';
    _experienceYearsController.text = widget.profile.experienceYears?.toString() ?? '';
    _cityController.text = widget.profile.cityId ?? '';
    _selectedGender = widget.profile.gender;
    _selectedDate = widget.profile.dob;
    _skills.addAll(widget.profile.skills);
    _interests.addAll(widget.profile.interests);
    _linkedinController.text = widget.profile.socialLinks?.linkedin ?? '';
    _facebookController.text = widget.profile.socialLinks?.facebook ?? '';
    _instagramController.text = widget.profile.socialLinks?.instagram ?? '';
    _websiteController.text = widget.profile.socialLinks?.website ?? widget.profile.website ?? '';
  }

  Future<void> _fetchProfileData() async {
    try {
      final result = await _profileService.getProfile();
      
      if (mounted && result['success'] == true) {
        final data = result['data'];
        
        // Extract profile data from API response
        Map<String, dynamic> profileData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            profileData = data['data'] as Map<String, dynamic>;
          } else {
            profileData = data;
          }
        } else {
          profileData = {};
        }

        // Update all fields from API response
        setState(() {
          _firstNameController.text = profileData['first_name']?.toString() ?? _firstNameController.text;
          _lastNameController.text = profileData['last_name']?.toString() ?? _lastNameController.text;
          _companyNameController.text = profileData['company_name']?.toString() ?? _companyNameController.text;
          _designationController.text = profileData['designation']?.toString() ?? _designationController.text;
          _aboutController.text = profileData['about']?.toString() ?? 
                                 profileData['short_bio']?.toString() ?? 
                                 profileData['bio']?.toString() ?? 
                                 _aboutController.text;
          _experienceSummaryController.text = profileData['experience_summary']?.toString() ?? _experienceSummaryController.text;
          _experienceYearsController.text = profileData['experience_years']?.toString() ?? _experienceYearsController.text;
          _cityController.text = profileData['city']?.toString() ?? 
                                profileData['city_id']?.toString() ?? 
                                _cityController.text;
          
          // Gender
          _selectedGender = profileData['gender']?.toString() ?? _selectedGender;
          
          // Date of Birth
          if (profileData['dob'] != null) {
            try {
              if (profileData['dob'] is String) {
                _selectedDate = DateTime.tryParse(profileData['dob']) ?? _selectedDate;
              }
            } catch (e) {
              // Keep existing date if parsing fails
            }
          }
          
          // Skills
          if (profileData['skills'] != null) {
            if (profileData['skills'] is List) {
              _skills.clear();
              _skills.addAll((profileData['skills'] as List).map((e) => e.toString()).toList());
            }
          }
          
          // Interests
          if (profileData['interests'] != null) {
            if (profileData['interests'] is List) {
              _interests.clear();
              _interests.addAll((profileData['interests'] as List).map((e) => e.toString()).toList());
            }
          }
          
          // Social Links
          if (profileData['social_links'] != null && profileData['social_links'] is Map) {
            final socialLinks = profileData['social_links'] as Map<String, dynamic>;
            _linkedinController.text = socialLinks['linkedin']?.toString() ?? _linkedinController.text;
            _facebookController.text = socialLinks['facebook']?.toString() ?? _facebookController.text;
            _instagramController.text = socialLinks['instagram']?.toString() ?? _instagramController.text;
            _websiteController.text = socialLinks['website']?.toString() ?? _websiteController.text;
          }
        });
      }
    } catch (e) {
      // If API fetch fails, keep the initial data
      print('Error fetching profile data: $e');
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _companyNameController.dispose();
    _designationController.dispose();
    _aboutController.dispose();
    _experienceSummaryController.dispose();
    _experienceYearsController.dispose();
    _cityController.dispose();
    _linkedinController.dispose();
    _facebookController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    _skillController.dispose();
    _interestController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColor.buttonbackgroundcolor,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _addSkill() {
    if (_skillController.text.trim().isNotEmpty) {
      setState(() {
        _skills.add(_skillController.text.trim());
        _skillController.clear();
      });
    }
  }

  void _removeSkill(int index) {
    setState(() {
      _skills.removeAt(index);
    });
  }

  void _addInterest() {
    if (_interestController.text.trim().isNotEmpty) {
      setState(() {
        _interests.add(_interestController.text.trim());
        _interestController.clear();
      });
    }
  }

  void _removeInterest(int index) {
    setState(() {
      _interests.removeAt(index);
    });
  }

  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _selectedProfileImage = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Picking Image: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showImageSourceDialog() async {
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
                leading: const Icon(Icons.photo_library, color: AppColor.buttonbackgroundcolor),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickProfileImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: AppColor.buttonbackgroundcolor),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickProfileImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadProfileImage() async {
    if (_selectedProfileImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select An Image First'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isUploadingImage = true;
    });

    try {
      // Upload image to /files/upload endpoint
      final result = await _profileService.uploadFile(_selectedProfileImage!);

      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });

        if (result['success'] == true) {
          // Store the file ID for profile update
          final uploadedId = result['file_id'] as String?;
          setState(() {
            _profilePhotoId = uploadedId;
          });

          // Debug: Print stored ID
          print('Stored profile photo ID: $_profilePhotoId');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Profile Picture Uploaded Successfully'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          // Show detailed error message
          final errorMessage = result['message'] ?? 'Failed To Upload Profile Picture';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Uploading Image: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _submitProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select Your Gender'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select Your Date Of Birth'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Verify user is authenticated
      final token = await _authStorage.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please Login Again To Continue'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Upload image first if a new image is selected but not yet uploaded
      if (_selectedProfileImage != null && _profilePhotoId == null) {
        setState(() {
          _isUploadingImage = true;
        });

        try {
          final uploadResult = await _profileService.uploadFile(_selectedProfileImage!);
          
          if (uploadResult['success'] == true) {
            final uploadedId = uploadResult['file_id'] as String?;
            setState(() {
              _profilePhotoId = uploadedId;
              _isUploadingImage = false;
            });
            print('Image uploaded successfully. File ID: $_profilePhotoId');
          } else {
            setState(() {
              _isUploadingImage = false;
              _isLoading = false;
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(uploadResult['message'] ?? 'Failed To Upload Profile Picture'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 4),
                ),
              );
            }
            return;
          }
        } catch (e) {
          setState(() {
            _isUploadingImage = false;
            _isLoading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error Uploading Image: ${e.toString()}'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      }

      // Call API to update profile
      // Include profile photo ID if it was uploaded
      print('Submitting profile with photo ID: $_profilePhotoId');
      
      final result = await _profileService.updateProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        companyName: _companyNameController.text.trim(),
        designation: _designationController.text.trim(),
        about: _aboutController.text.trim(),
        gender: _selectedGender!,
        dob: _selectedDate!,
        experienceYears: int.tryParse(_experienceYearsController.text) ?? 0,
        experienceSummary: _experienceSummaryController.text.trim(),
        city: _cityController.text.trim().isNotEmpty ? _cityController.text.trim() : null,
        skills: _skills,
        interests: _interests,
        linkedin: _linkedinController.text.trim().isNotEmpty ? _linkedinController.text.trim() : null,
        facebook: _facebookController.text.trim().isNotEmpty ? _facebookController.text.trim() : null,
        instagram: _instagramController.text.trim().isNotEmpty ? _instagramController.text.trim() : null,
        website: _websiteController.text.trim().isNotEmpty ? _websiteController.text.trim() : null,
        profilePhotoId: _profilePhotoId, // Include profile photo ID if uploaded
      );

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Profile Updated Successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to indicate success
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Failed To Update Profile'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final screenHeight = mediaQuery.size.height;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600;
    final isLargeTablet = screenWidth >= 900;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallPhone) {
        return base * 0.85;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Edit Profile',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: scaleFor(20),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? scaleFor(24) : scaleFor(16),
          vertical: scaleFor(16),
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Profile Picture Upload Section
              Text(
                'Profile Picture',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.w500,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(12)),
              Row(
                children: [
                  // Image Preview - Round Shape
                  Container(
                    width: scaleFor(100),
                    height: scaleFor(100),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.buttonbackgroundcolor,
                        width: 2,
                      ),
                    ),
                    child: ClipOval(
                      child: _selectedProfileImage != null
                          ? Image.file(
                              _selectedProfileImage!,
                              fit: BoxFit.cover,
                            )
                          : (widget.profile.avatar.startsWith('http')
                              ? Image.network(
                                  widget.profile.avatar,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey.shade200,
                                      child: Icon(
                                        Icons.person,
                                        size: scaleFor(50),
                                        color: Colors.grey.shade400,
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  color: Colors.grey.shade200,
                                  child: Icon(
                                    Icons.person,
                                    size: scaleFor(50),
                                    color: Colors.grey.shade400,
                                  ),
                                )),
                    ),
                  ),
                  SizedBox(width: scaleFor(16)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isUploadingImage ? null : _showImageSourceDialog,
                          icon: Icon(
                            Icons.camera_alt,
                            size: scaleFor(18),
                            color: Colors.white,
                          ),
                          label: Text(
                            'Select Image',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: scaleFor(14),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.buttonbackgroundcolor,
                            padding: EdgeInsets.symmetric(
                              horizontal: scaleFor(12),
                              vertical: scaleFor(10),
                            ),
                          ),
                        ),
                        if (_selectedProfileImage != null) ...[
                          SizedBox(height: scaleFor(8)),
                          Text(
                            '✓ Image selected (will be uploaded on save)',
                            style: TextStyle(
                              fontSize: scaleFor(12),
                              color: Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: scaleFor(20)),

              // First Name
              CustomTextField(
                controller: _firstNameController,
                label: 'First Name',
                hint: 'Enter your first name',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'First name is required';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // Last Name
              CustomTextField(
                controller: _lastNameController,
                label: 'Last Name',
                hint: 'Enter your last name',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Last name is required';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // Company Name
              CustomTextField(
                controller: _companyNameController,
                label: 'Company Name',
                hint: 'Enter your company name',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Company name is required';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // Designation
              CustomTextField(
                controller: _designationController,
                label: 'Designation',
                hint: 'Enter your designation',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Designation is required';
                  }
                  return null;
                },
              ),
              SizedBox(height: screenHeight * 0.025),

              // About Section
              CustomTextField(
                controller: _aboutController,
                label: 'About',
                hint: 'Tell us about yourself...',
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'About is required';
                  }
                  if (value.trim().length < 20) {
                    return 'Please provide at least 20 characters';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // Gender Section
              Text(
                'Gender',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.w500,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(12)),
              // Always horizontal gender selection
              Row(
                children: [
                  Expanded(
                    child: _buildGenderRadioTile(
                      'Male',
                      'male',
                      scaleFor,
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  Expanded(
                    child: _buildGenderRadioTile(
                      'Female',
                      'female',
                      scaleFor,
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  Expanded(
                    child: _buildGenderRadioTile(
                      'Other',
                      'other',
                      scaleFor,
                    ),
                  ),
                ],
              ),
              SizedBox(height: scaleFor(20)),

              // Date of Birth
              Text(
                'Date of Birth',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.w500,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(12)),
              InkWell(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: scaleFor(16),
                    vertical: scaleFor(12),
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(scaleFor(10)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        color: Colors.grey.shade600,
                        size: scaleFor(20),
                      ),
                      SizedBox(width: scaleFor(12)),
                      Text(
                        _selectedDate != null
                            ? DateFormat('yyyy-MM-dd').format(_selectedDate!)
                            : 'Select date of birth',
                        style: TextStyle(
                          fontSize: scaleFor(16),
                          color: _selectedDate != null ? Colors.black : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),

              // Experience Years
              CustomTextField(
                controller: _experienceYearsController,
                label: 'Years of Experience',
                hint: 'e.g., 5',
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Experience years is required';
                  }
                  final years = int.tryParse(value);
                  if (years == null || years < 0) {
                    return 'Please enter a valid number';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // Experience Summary
              CustomTextField(
                controller: _experienceSummaryController,
                label: 'Experience Summary',
                hint: 'Brief summary of your professional experience...',
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Experience summary is required';
                  }
                  if (value.trim().length < 20) {
                    return 'Please provide at least 20 characters';
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(20)),

              // City
              CustomTextField(
                controller: _cityController,
                label: 'City',
                hint: 'Enter your city',
                keyboardType: TextInputType.text,
              ),
              SizedBox(height: scaleFor(20)),

              // Skills Section
              Text(
                'Skills',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.w500,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(12)),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _skillController,
                      label: '',
                      hint: 'Add a skill',
                      onSubmitted: (_) => _addSkill(),
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  ElevatedButton(
                    onPressed: _addSkill,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      padding: EdgeInsets.symmetric(
                        horizontal: scaleFor(20),
                        vertical: scaleFor(16),
                      ),
                    ),
                    child: Text(
                      'Add',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: scaleFor(14),
                      ),
                    ),
                  ),
                ],
              ),
              if (_skills.isNotEmpty) ...[
                SizedBox(height: scaleFor(12)),
                Wrap(
                  spacing: scaleFor(8),
                  runSpacing: scaleFor(8),
                  children: _skills.asMap().entries.map((entry) {
                    return Chip(
                      label: Text(
                        entry.value,
                        style: TextStyle(fontSize: scaleFor(14)),
                      ),
                      onDeleted: () => _removeSkill(entry.key),
                      deleteIcon: Icon(Icons.close, size: scaleFor(18)),
                      backgroundColor: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: scaleFor(20)),

              // Interests Section
              Text(
                'Interests',
                style: TextStyle(
                  fontSize: scaleFor(16),
                  fontWeight: FontWeight.w500,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(12)),
              Row(
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: _interestController,
                      label: '',
                      hint: 'Add an interest',
                      onSubmitted: (_) => _addInterest(),
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  ElevatedButton(
                    onPressed: _addInterest,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.buttonbackgroundcolor,
                      padding: EdgeInsets.symmetric(
                        horizontal: scaleFor(20),
                        vertical: scaleFor(16),
                      ),
                    ),
                    child: Text(
                      'Add',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: scaleFor(14),
                      ),
                    ),
                  ),
                ],
              ),
              if (_interests.isNotEmpty) ...[
                SizedBox(height: scaleFor(12)),
                Wrap(
                  spacing: scaleFor(8),
                  runSpacing: scaleFor(8),
                  children: _interests.asMap().entries.map((entry) {
                    return Chip(
                      label: Text(
                        entry.value,
                        style: TextStyle(fontSize: scaleFor(14)),
                      ),
                      onDeleted: () => _removeInterest(entry.key),
                      deleteIcon: Icon(Icons.close, size: scaleFor(18)),
                      backgroundColor: AppColor.buttonbackgroundcolor.withOpacity(0.1),
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: scaleFor(20)),

              // Social Links Section (Optional)
              Text(
                'Social Links (Optional)',
                style: TextStyle(
                  fontSize: scaleFor(18),
                  fontWeight: FontWeight.w600,
                  color: AppColor.headingtext,
                ),
              ),
              SizedBox(height: scaleFor(16)),
              CustomTextField(
                controller: _linkedinController,
                label: 'LinkedIn (Optional)',
                hint: 'https://linkedin.com/in/username',
                keyboardType: TextInputType.url,
                validator: (value) {
                  // Optional field - only validate format if provided
                  if (value != null && value.trim().isNotEmpty) {
                    if (!value.trim().startsWith('http://') && 
                        !value.trim().startsWith('https://')) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(16)),
              CustomTextField(
                controller: _facebookController,
                label: 'Facebook (Optional)',
                hint: 'https://facebook.com/username',
                keyboardType: TextInputType.url,
                validator: (value) {
                  // Optional field - only validate format if provided
                  if (value != null && value.trim().isNotEmpty) {
                    if (!value.trim().startsWith('http://') && 
                        !value.trim().startsWith('https://')) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(16)),
              CustomTextField(
                controller: _instagramController,
                label: 'Instagram (Optional)',
                hint: 'https://instagram.com/username',
                keyboardType: TextInputType.url,
                validator: (value) {
                  // Optional field - only validate format if provided
                  if (value != null && value.trim().isNotEmpty) {
                    if (!value.trim().startsWith('http://') && 
                        !value.trim().startsWith('https://')) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(16)),
              CustomTextField(
                controller: _websiteController,
                label: 'Website (Optional)',
                hint: 'https://yourwebsite.com',
                keyboardType: TextInputType.url,
                validator: (value) {
                  // Optional field - only validate format if provided
                  if (value != null && value.trim().isNotEmpty) {
                    if (!value.trim().startsWith('http://') && 
                        !value.trim().startsWith('https://')) {
                      return 'Please enter a valid URL';
                    }
                  }
                  return null;
                },
              ),
              SizedBox(height: scaleFor(32)),

              // Submit Button
              CustomButton(
                text: 'Save Changes',
                onPressed: _submitProfile,
                isLoading: _isLoading,
                backgroundColor: AppColor.buttonbackgroundcolor,
                height: scaleFor(50),
                fontSize: scaleFor(16),
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenderRadioTile(
    String label,
    String value,
    double Function(double) scaleFor,
  ) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedGender = value;
        });
      },
      borderRadius: BorderRadius.circular(scaleFor(12)),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(12),
          vertical: scaleFor(14),
        ),
        decoration: BoxDecoration(
          color: _selectedGender == value
              ? AppColor.buttonbackgroundcolor.withOpacity(0.1)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(scaleFor(12)),
          border: Border.all(
            color: _selectedGender == value
                ? AppColor.buttonbackgroundcolor
                : Colors.grey.shade300,
            width: _selectedGender == value ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Radio<String>(
              value: value,
              groupValue: _selectedGender,
              onChanged: (String? newValue) {
                setState(() {
                  _selectedGender = newValue;
                });
              },
              activeColor: AppColor.buttonbackgroundcolor,
            ),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: scaleFor(14),
                  fontWeight: _selectedGender == value
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: _selectedGender == value
                      ? AppColor.buttonbackgroundcolor
                      : Colors.grey.shade700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
