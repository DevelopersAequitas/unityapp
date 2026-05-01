import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/custom_button.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/screen/image_editor_screen.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:sizer/sizer.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:iconsax/iconsax.dart';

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
  String? _coverPhotoId; // Store cover photo ID after upload
  File? _selectedCoverImage;
  bool _isUploadingCoverImage = false;
  String? _coverPhotoUrl; // Store existing cover photo URL
  String? _selectedDefaultCoverUrl; // Store selected default cover image URL

  // Safely parse date of birth strings from API in multiple common formats
  DateTime? _parseDobString(String? dobString) {
    if (dobString == null) return null;
    final value = dobString.trim();
    if (value.isEmpty) return null;

    // Try Dart's built‑in parser first
    try {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) {
        return parsed;
      }
    } catch (_) {}

    // Fallback to common backend formats
    const patterns = [
      'yyyy-MM-dd',
      'yyyy/MM/dd',
      'dd-MM-yyyy',
      'dd/MM/yyyy',
      'MM/dd/yyyy',
      'yyyy-MM-dd HH:mm:ss',
      'yyyy-MM-ddTHH:mm:ss',
    ];

    for (final pattern in patterns) {
      try {
        return DateFormat(pattern).parseStrict(value);
      } catch (_) {}
    }

    return null;
  }

  // Default cover images list
  static const List<String> _defaultCoverImages = [
    'https://peersunity.com/storage/uploads/2026/01/23/c06b8060-51af-43db-9799-e938360789ef.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/2c40a74f-1d9e-4d74-b712-c7244c8a92fe.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/98327b16-eed0-47a0-926c-eeb5b0277969.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/961165a7-6644-4c8f-972c-fd1a727e3685.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/f29cb68c-e614-43ab-9a89-e256518a8650.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/35d022b5-39b7-40bc-9869-80368b15d914.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/23bc4807-adb2-4268-878f-ee8863d084ab.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/defb8b63-5a58-4f9e-b00f-9065ae14cc0e.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/ebbb8eff-a6d8-4f4d-8294-7d80f80ad890.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/cb464d51-d8aa-4100-9a2f-f3cc368d078a.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/196a9d4f-0132-4051-8d8b-d84791c53d99.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/314b496f-c2a6-4a14-862c-3651290f8929.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/3266a654-24b6-4827-aa9b-583c4375976c.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/94ccca24-e5da-47e3-a146-d2f72a2b42c4.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/95c11c22-7973-4fa0-93f1-ad709df9c2c1.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/d8dc3679-b4ec-4940-afff-f7083aabcf00.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/c1b902dc-17f8-472a-a3ea-ed0232981d1c.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/ae34a0f7-70dc-462d-9baf-6aaf798504fb.webp',
    'https://peersunity.com/storage/uploads/2026/01/23/4e92e9c8-1d9f-49ef-9ec7-19f78b141112.webp',
  ];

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
    _experienceYearsController.text =
        widget.profile.experienceYears?.toString() ?? '';
    _cityController.text = widget.profile.cityId ?? '';
    _selectedGender = widget.profile.gender;
    _selectedDate = widget.profile.dob;
    _skills.addAll(widget.profile.skills);
    _interests.addAll(widget.profile.interests);
    _linkedinController.text = widget.profile.socialLinks?.linkedin ?? '';
    _facebookController.text = widget.profile.socialLinks?.facebook ?? '';
    _instagramController.text = widget.profile.socialLinks?.instagram ?? '';
    _websiteController.text =
        widget.profile.socialLinks?.website ?? widget.profile.website ?? '';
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
          _firstNameController.text =
              profileData['first_name']?.toString() ??
              _firstNameController.text;
          _lastNameController.text =
              profileData['last_name']?.toString() ?? _lastNameController.text;
          _companyNameController.text =
              profileData['company_name']?.toString() ??
              _companyNameController.text;
          _designationController.text =
              profileData['designation']?.toString() ??
              _designationController.text;
          _aboutController.text =
              profileData['about']?.toString() ??
              profileData['short_bio']?.toString() ??
              profileData['bio']?.toString() ??
              _aboutController.text;
          _experienceSummaryController.text =
              profileData['experience_summary']?.toString() ??
              _experienceSummaryController.text;
          _experienceYearsController.text =
              profileData['experience_years']?.toString() ??
              _experienceYearsController.text;
          final cityData = profileData['city'];
          if (cityData is Map) {
            _cityController.text =
                cityData['name']?.toString() ?? _cityController.text;
          } else if (cityData != null) {
            _cityController.text = cityData.toString();
          } else {
            _cityController.text =
                profileData['city_id']?.toString() ?? _cityController.text;
          }

          // Gender
          _selectedGender =
              profileData['gender']?.toString() ?? _selectedGender;

          // Date of Birth - auto‑parse and format from multiple possible API formats
          if (profileData['dob'] != null && profileData['dob'] is String) {
            final parsedDob = _parseDobString(profileData['dob'] as String);
            if (parsedDob != null) {
              _selectedDate = parsedDob;
            }
          }

          // Skills
          if (profileData['skills'] != null) {
            if (profileData['skills'] is List) {
              _skills.clear();
              _skills.addAll(
                (profileData['skills'] as List)
                    .map((e) => e.toString())
                    .toList(),
              );
            }
          }

          // Interests
          if (profileData['interests'] != null) {
            if (profileData['interests'] is List) {
              _interests.clear();
              _interests.addAll(
                (profileData['interests'] as List)
                    .map((e) => e.toString())
                    .toList(),
              );
            }
          }

          // Social Links
          if (profileData['social_links'] != null &&
              profileData['social_links'] is Map) {
            final socialLinks =
                profileData['social_links'] as Map<String, dynamic>;
            _linkedinController.text =
                socialLinks['linkedin']?.toString() ?? _linkedinController.text;
            _facebookController.text =
                socialLinks['facebook']?.toString() ?? _facebookController.text;
            _instagramController.text =
                socialLinks['instagram']?.toString() ??
                _instagramController.text;
            _websiteController.text =
                socialLinks['website']?.toString() ?? _websiteController.text;
          }

          // Cover Photo URL
          _coverPhotoUrl =
              profileData['cover_photo_url']?.toString() ??
              profileData['cover_photo']?.toString();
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
      initialDate:
          _selectedDate ??
          DateTime.now().subtract(const Duration(days: 365 * 25)),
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

      if (image != null && mounted) {
        // Navigate to image editor screen for profile picture
        final result = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(
            builder: (context) => ImageEditorScreen(
              imageFile: File(image.path),
              editType: ImageEditType.profilePicture,
              title: 'Edit Profile Picture',
            ),
          ),
        );

        if (result != null && result['success'] == true) {
          final croppedFile = result['file'] as File;
          setState(() {
            _selectedProfileImage = croppedFile;
          });
        }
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

  Future<void> _pickCoverImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        // Navigate to shared image editor screen for cover photos
        final result = await Navigator.push<Map<String, dynamic>>(
          context,
          MaterialPageRoute(
            builder: (context) => ImageEditorScreen(
              imageFile: File(image.path),
              editType: ImageEditType.coverPhoto,
              title: 'Crop Cover Photo',
            ),
          ),
        );

        if (result != null && result['success'] == true) {
          final croppedFile = result['file'] as File;
          setState(() {
            _selectedCoverImage = croppedFile;
            _selectedDefaultCoverUrl = null; // Clear any selected default image
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Picking Cover Image: ${e.toString()}'),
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
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(2.5.h)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  Iconsax.gallery,
                  color: AppColor.buttonbackgroundcolor,
                  size: 24.sp,
                ),
                title: Text('Choose from Gallery', style: AppTypography.body),
                onTap: () {
                  Navigator.pop(context);
                  _pickProfileImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(
                  Iconsax.camera,
                  color: AppColor.buttonbackgroundcolor,
                  size: 24.sp,
                ),
                title: Text('Take a Photo', style: AppTypography.body),
                onTap: () {
                  Navigator.pop(context);
                  _pickProfileImage(ImageSource.camera);
                },
              ),
              SizedBox(height: 1.h),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCoverImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: 85.h,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(2.5.h)),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.5.h),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select Cover Photo',
                        style: AppTypography.title.withColor(Colors.black87),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 24.sp),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(4.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Upload Custom Image Section
                      Text(
                        'Upload your own',
                        style: AppTypography.body.semiBold.withColor(
                          Colors.black87,
                        ),
                      ),
                      SizedBox(height: 1.5.h),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                Navigator.pop(context);
                                _pickCoverImage(ImageSource.gallery);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4.w,
                                  vertical: 1.2.h,
                                ),
                                constraints: BoxConstraints(minHeight: 5.h),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: AppColor.buttonbackgroundcolor,
                                    width: 1.5,
                                  ),
                                  color: AppColor.buttonbackgroundcolor
                                      .withOpacity(0.06),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Iconsax.gallery,
                                      size: 16.sp,
                                      color: AppColor.buttonbackgroundcolor,
                                    ),
                                    SizedBox(width: 2.w),
                                    Flexible(
                                      child: Text(
                                        'Choose from Gallery',
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography
                                            .captionSmall
                                            .semiBold
                                            .withColor(
                                              AppColor.buttonbackgroundcolor,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                Navigator.pop(context);
                                _pickCoverImage(ImageSource.camera);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4.w,
                                  vertical: 1.2.h,
                                ),
                                constraints: BoxConstraints(minHeight: 5.h),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: AppColor.buttonbackgroundcolor,
                                    width: 1.5,
                                  ),
                                  color: AppColor.buttonbackgroundcolor
                                      .withOpacity(0.06),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Iconsax.camera,
                                      size: 16.sp,
                                      color: AppColor.buttonbackgroundcolor,
                                    ),
                                    SizedBox(width: 2.w),
                                    Flexible(
                                      child: Text(
                                        'Take Photo',
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography
                                            .captionSmall
                                            .semiBold
                                            .withColor(
                                              AppColor.buttonbackgroundcolor,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 3.h),
                      // Default Images Section
                      Text(
                        'Suggested photos',
                        style: AppTypography.body.semiBold.withColor(
                          Colors.black87,
                        ),
                      ),
                      SizedBox(height: 1.5.h),
                      // Grid of default images
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 100.w > 600 ? 4 : 3,
                          crossAxisSpacing: 2.w,
                          mainAxisSpacing: 2.w,
                          childAspectRatio: 1.6,
                        ),
                        itemCount: _defaultCoverImages.length,
                        itemBuilder: (context, index) {
                          final imageUrl = _defaultCoverImages[index];
                          final isSelected =
                              _selectedDefaultCoverUrl == imageUrl;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedDefaultCoverUrl = imageUrl;
                                _selectedCoverImage =
                                    null; // Clear custom image if default is selected
                                _coverPhotoId = null; // Clear uploaded ID
                              });
                              Navigator.pop(context);
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(1.h),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColor.buttonbackgroundcolor
                                      : Colors.grey.shade300,
                                  width: isSelected ? 0.4.w : 0.15.w,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey.shade200,
                                              child: Icon(
                                                Icons.broken_image,
                                                color: Colors.grey.shade400,
                                              ),
                                            );
                                          },
                                    ),
                                    if (isSelected)
                                      Container(
                                        color: AppColor.buttonbackgroundcolor
                                            .withOpacity(0.3),
                                        child: const Center(
                                          child: Icon(
                                            Icons.check_circle,
                                            color: Colors.white,
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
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
              content: Text(
                result['message'] ?? 'Profile Picture Uploaded Successfully',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          // Show detailed error message
          final errorMessage =
              result['message'] ?? 'Failed To Upload Profile Picture';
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

  Future<File?> _downloadImageFromUrl(String url) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;
        // Create a temporary file
        final tempDir = Directory.systemTemp;
        final fileName = url.split('/').last;
        final file = File('${tempDir.path}/cover_$fileName');
        await file.writeAsBytes(bytes);
        return file;
      }
      return null;
    } catch (e) {
      print('Error downloading image: $e');
      return null;
    }
  }

  Future<void> _uploadCoverImage() async {
    if (_selectedCoverImage == null && _selectedDefaultCoverUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please Select A Cover Image First'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isUploadingCoverImage = true;
    });

    try {
      File? imageFile;

      // If custom image is selected, use it
      if (_selectedCoverImage != null) {
        imageFile = _selectedCoverImage;
      }
      // If default image URL is selected, download it first
      else if (_selectedDefaultCoverUrl != null) {
        imageFile = await _downloadImageFromUrl(_selectedDefaultCoverUrl!);
        if (imageFile == null) {
          if (mounted) {
            setState(() {
              _isUploadingCoverImage = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to download selected image'),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      }

      if (imageFile == null) {
        if (mounted) {
          setState(() {
            _isUploadingCoverImage = false;
          });
        }
        return;
      }

      // Upload image to /files/upload endpoint
      final result = await _profileService.uploadFile(imageFile);

      if (mounted) {
        setState(() {
          _isUploadingCoverImage = false;
        });

        if (result['success'] == true) {
          // Store the file ID for profile update
          final uploadedId = result['file_id'] as String?;
          setState(() {
            _coverPhotoId = uploadedId;
          });

          // Debug: Print stored ID
          print('Stored cover photo ID: $_coverPhotoId');

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? 'Cover Image Uploaded Successfully',
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          // Show detailed error message
          final errorMessage =
              result['message'] ?? 'Failed To Upload Cover Image';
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
          _isUploadingCoverImage = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error Uploading Cover Image: ${e.toString()}'),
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

      // Upload profile image first if a new image is selected but not yet uploaded
      if (_selectedProfileImage != null && _profilePhotoId == null) {
        setState(() {
          _isUploadingImage = true;
        });

        try {
          final uploadResult = await _profileService.uploadFile(
            _selectedProfileImage!,
          );

          if (uploadResult['success'] == true) {
            final uploadedId = uploadResult['file_id'] as String?;
            setState(() {
              _profilePhotoId = uploadedId;
              _isUploadingImage = false;
            });
            print(
              'Profile image uploaded successfully. File ID: $_profilePhotoId',
            );
          } else {
            setState(() {
              _isUploadingImage = false;
              _isLoading = false;
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    uploadResult['message'] ??
                        'Failed To Upload Profile Picture',
                  ),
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
                content: Text('Error Uploading Profile Image: ${e.toString()}'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      }

      // Upload cover image first if a new image is selected but not yet uploaded
      if ((_selectedCoverImage != null || _selectedDefaultCoverUrl != null) &&
          _coverPhotoId == null) {
        setState(() {
          _isUploadingCoverImage = true;
        });

        try {
          File? imageFile;

          // If custom image is selected, use it
          if (_selectedCoverImage != null) {
            imageFile = _selectedCoverImage;
          }
          // If default image URL is selected, download it first
          else if (_selectedDefaultCoverUrl != null) {
            imageFile = await _downloadImageFromUrl(_selectedDefaultCoverUrl!);
            if (imageFile == null) {
              setState(() {
                _isUploadingCoverImage = false;
                _isLoading = false;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to download selected cover image'),
                    backgroundColor: Colors.red,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
              return;
            }
          }

          if (imageFile != null) {
            final uploadResult = await _profileService.uploadFile(imageFile);

            if (uploadResult['success'] == true) {
              final uploadedId = uploadResult['file_id'] as String?;
              setState(() {
                _coverPhotoId = uploadedId;
                _isUploadingCoverImage = false;
              });
              print(
                'Cover image uploaded successfully. File ID: $_coverPhotoId',
              );
            } else {
              setState(() {
                _isUploadingCoverImage = false;
                _isLoading = false;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      uploadResult['message'] ?? 'Failed To Upload Cover Image',
                    ),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
              return;
            }
          }
        } catch (e) {
          setState(() {
            _isUploadingCoverImage = false;
            _isLoading = false;
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error Uploading Cover Image: ${e.toString()}'),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      }

      // Call API to update profile
      // Include profile photo ID and cover photo ID if they were uploaded
      print(
        'Submitting profile with profile photo ID: $_profilePhotoId, cover photo ID: $_coverPhotoId',
      );

      final result = await _profileService.updateProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        companyName: _companyNameController.text.trim(),
        designation: _designationController.text.trim(),
        about: _aboutController.text.trim(),
        gender: _selectedGender ?? widget.profile.gender ?? '',
        dob: _selectedDate ?? widget.profile.dob ?? DateTime.now(),
        experienceYears: _experienceYearsController.text.trim().isEmpty
            ? (widget.profile.experienceYears ?? 0)
            : (int.tryParse(_experienceYearsController.text) ?? 0),
        experienceSummary: _experienceSummaryController.text.trim().isEmpty
            ? (widget.profile.experienceSummary ?? '')
            : _experienceSummaryController.text.trim(),
        city: _cityController.text.trim().isNotEmpty
            ? _cityController.text.trim()
            : null,
        skills: _skills,
        interests: _interests,
        linkedin: _linkedinController.text.trim().isNotEmpty
            ? _linkedinController.text.trim()
            : null,
        facebook: _facebookController.text.trim().isNotEmpty
            ? _facebookController.text.trim()
            : null,
        instagram: _instagramController.text.trim().isNotEmpty
            ? _instagramController.text.trim()
            : null,
        website: _websiteController.text.trim().isNotEmpty
            ? _websiteController.text.trim()
            : null,
        profilePhotoId: _profilePhotoId, // Include profile photo ID if uploaded
        coverPhotoId: _coverPhotoId, // Include cover photo ID if uploaded
      );

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result['message'] ?? 'Profile Updated Successfully!',
              ),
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
    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.white,
      appBar: SharedAppBar(title: Text('Edit Profile')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 2.h),
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submitProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.buttonbackgroundcolor,
              padding: EdgeInsets.symmetric(vertical: 1.8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(1.5.h),
              ),
              elevation: 0,
            ),
            child: _isLoading
                ? SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white,
                      ),
                    ),
                  )
                : Text(
                    'Save Changes',
                    style: AppTypography.titleSmall.semiBold.withColor(
                      Colors.white,
                    ),
                  ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 12.h),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover Image Upload Section
              Row(
                children: [
                  Icon(
                    Iconsax.image,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Cover Image',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  // Banner container with fixed aspect ratio similar to LinkedIn cover
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1.5.h),
                      border: Border.all(
                        color: Colors.grey.shade300,
                        width: 0.15.w,
                      ),
                    ),
                    child: AspectRatio(
                      // Fixed cover photo aspect ratio (16:4 - compact banner)
                      // Matches the image editor for consistent display
                      aspectRatio: 16 / 4,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(1.4.h),
                        child: _selectedCoverImage != null
                            ? Image.file(
                                _selectedCoverImage!,
                                fit: BoxFit.fitWidth,
                                alignment: Alignment.center,
                              )
                            : _selectedDefaultCoverUrl != null
                            ? Image.network(
                                _selectedDefaultCoverUrl!,
                                fit: BoxFit.fitWidth,
                                alignment: Alignment.center,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppColor.primaryUltraLight,
                                          AppColor.primaryUltraLight
                                              .withOpacity(0.8),
                                          Colors.white.withOpacity(0.5),
                                        ],
                                      ),
                                    ),
                                    child: Icon(
                                      Iconsax.image,
                                      size: 6.h,
                                      color: Colors.grey.shade400,
                                    ),
                                  );
                                },
                              )
                            : (_coverPhotoUrl != null &&
                                  _coverPhotoUrl!.isNotEmpty &&
                                  _coverPhotoUrl!.startsWith('http'))
                            ? Image.network(
                                _coverPhotoUrl!,
                                fit: BoxFit.fitWidth,
                                alignment: Alignment.center,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppColor.primaryUltraLight,
                                          AppColor.primaryUltraLight
                                              .withOpacity(0.8),
                                          Colors.white.withOpacity(0.5),
                                        ],
                                      ),
                                    ),
                                    child: Icon(
                                      Iconsax.image,
                                      size: 6.h,
                                      color: Colors.grey.shade400,
                                    ),
                                  );
                                },
                              )
                            : Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppColor.primaryUltraLight,
                                      AppColor.primaryUltraLight.withOpacity(
                                        0.8,
                                      ),
                                      Colors.white.withOpacity(0.5),
                                    ],
                                  ),
                                ),
                                child: Icon(
                                  Icons.image,
                                  size: 6.h,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                      ),
                    ),
                  ),
                  // Edit Button Overlay - positioned at top right
                  Positioned(
                    top: 1.5.h,
                    right: 3.w,
                    child: GestureDetector(
                      onTap: _isUploadingCoverImage
                          ? null
                          : _showCoverImageSourceDialog,
                      child: Container(
                        padding: EdgeInsets.all(1.2.h),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 0.25.w,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 1.h,
                              offset: Offset(0, 0.25.h),
                            ),
                          ],
                        ),
                        child: _isUploadingCoverImage
                            ? SizedBox(
                                width: 2.5.h,
                                height: 2.5.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 0.25.w,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                ),
                              )
                            : Icon(
                                Iconsax.edit,
                                size: 2.5.h,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedCoverImage != null ||
                  _selectedDefaultCoverUrl != null) ...[
                SizedBox(height: 1.h),
                Text(
                  '✓ Cover image selected (will be saved on submit)',
                  style: AppTypography.labelMedium.withColor(Colors.green),
                ),
              ],
              SizedBox(height: 2.5.h),

              // Profile Picture Upload Section
              Row(
                children: [
                  Icon(
                    Iconsax.user_square,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Profile Picture',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),
              Row(
                children: [
                  // Image Preview - Round Shape
                  Container(
                    width: 12.h,
                    height: 12.h,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.buttonbackgroundcolor,
                        width: 0.25.w,
                      ),
                    ),
                    child: ClipOval(
                      child: _selectedProfileImage != null
                          ? Image.file(
                              _selectedProfileImage!,
                              fit: BoxFit.cover,
                            )
                          : (widget.profile.avatar.isNotEmpty && widget.profile.avatar.startsWith('http')
                                ? Image.network(
                                    widget.profile.avatar,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return _buildDefaultAvatar();
                                    },
                                  )
                                : _buildDefaultAvatar()),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _isUploadingImage
                              ? null
                              : _showImageSourceDialog,
                          icon: Icon(
                            Iconsax.camera,
                            size: 18.sp,
                            color: Colors.white,
                          ),
                          label: Text(
                            'Select Image',
                            style: AppTypography.body.withColor(Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.buttonbackgroundcolor,
                            padding: EdgeInsets.symmetric(
                              horizontal: 3.w,
                              vertical: 1.2.h,
                            ),
                          ),
                        ),
                        if (_selectedProfileImage != null) ...[
                          SizedBox(height: 1.h),
                          Text(
                            '✓ Image selected (will be uploaded on save)',
                            style: AppTypography.caption.medium.withColor(
                              Colors.green,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 2.5.h),

              // Basic Fields
              _buildBasicField(
                _firstNameController,
                'First Name',
                'Enter your first name',
              ),
              _buildBasicField(
                _lastNameController,
                'Last Name',
                'Enter your last name',
              ),
              _buildBasicField(
                _companyNameController,
                'Company Name',
                'Enter your company name',
              ),
              _buildBasicField(
                _designationController,
                'Designation',
                'Enter your designation',
              ),

              // About Section
              CustomTextField(
                controller: _aboutController,
                label: 'About',
                hint: 'Tell us about yourself...',
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                validator: (value) {
                  // Optional in edit screen; only validate length when provided
                  if (value != null &&
                      value.trim().isNotEmpty &&
                      value.trim().length < 20) {
                    return 'Please provide at least 20 characters';
                  }
                  return null;
                },
              ),
              SizedBox(height: 2.5.h),

              // Gender Section - simple, responsive (vertical list avoids truncation on small screens)
              Row(
                children: [
                  Icon(
                    Iconsax.profile_2user,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Gender',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),
              _buildGenderOption('Male', 'male'),
              _buildGenderOption('Female', 'female'),
              _buildGenderOption('Other', 'other'),
              SizedBox(height: 2.5.h),

              // Date of Birth
              Row(
                children: [
                  Icon(
                    Iconsax.calendar_1,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Date of Birth',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),
              InkWell(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 4.w,
                    vertical: 1.5.h,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(1.2.h),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Iconsax.calendar_1,
                        color: Colors.grey.shade600,
                        size: 20.sp,
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        _selectedDate != null
                            ? DateFormat('yyyy-MM-dd').format(_selectedDate!)
                            : 'Select date of birth',
                        style: AppTypography.body.withColor(
                          _selectedDate != null
                              ? Colors.black
                              : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 2.5.h),

              // Experience Years
              CustomTextField(
                controller: _experienceYearsController,
                label: 'Years of Experience',
                hint: 'e.g., 5',
                keyboardType: TextInputType.number,
                validator: (value) {
                  // Optional in edit screen; only validate when user enters something
                  if (value != null && value.trim().isNotEmpty) {
                    final years = int.tryParse(value);
                    if (years == null || years < 0) {
                      return 'Please enter a valid number';
                    }
                  }
                  return null;
                },
              ),
              SizedBox(height: 2.5.h),

              // Experience Summary
              CustomTextField(
                controller: _experienceSummaryController,
                label: 'Experience Summary',
                hint: 'Brief summary of your professional experience...',
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                validator: (value) {
                  // Optional in edit screen; only validate length when provided
                  if (value != null &&
                      value.trim().isNotEmpty &&
                      value.trim().length < 20) {
                    return 'Please provide at least 20 characters';
                  }
                  return null;
                },
              ),
              SizedBox(height: 2.5.h),

              // City
              _buildBasicField(_cityController, 'City', 'Enter your city'),

              // Skills Section
              Row(
                children: [
                  Icon(
                    Iconsax.star_1,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Skills',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              // SizedBox(height: 1.5.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _skillController,
                        label: '',
                        hint: 'Add a skill',
                        onSubmitted: (_) => _addSkill(),
                      ),
                    ),
                    SizedBox(width: 2.w),
                    ElevatedButton(
                      onPressed: _addSkill,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.buttonbackgroundcolor,
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Add',
                        style: AppTypography.body.withColor(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              if (_skills.isNotEmpty) ...[
                SizedBox(height: 1.5.h),
                Wrap(
                  spacing: 2.w,
                  runSpacing: 1.h,
                  children: _skills.asMap().entries.map((entry) {
                    return Chip(
                      label: Text(entry.value, style: AppTypography.body),
                      onDeleted: () => _removeSkill(entry.key),
                      deleteIcon: Icon(Iconsax.close_circle, size: 18.sp),
                      backgroundColor: AppColor.buttonbackgroundcolor
                          .withOpacity(0.1),
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: 2.5.h),

              // Interests Section
              Row(
                children: [
                  Icon(
                    Iconsax.heart,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Interests',
                    style: AppTypography.titleSmall.medium.withColor(
                      AppColor.headingtext,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 1.5.h),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _interestController,
                        label: '',
                        hint: 'Add an interest',
                        onSubmitted: (_) => _addInterest(),
                      ),
                    ),
                    SizedBox(width: 2.w),
                    ElevatedButton(
                      onPressed: _addInterest,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.buttonbackgroundcolor,
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Add',
                        style: AppTypography.body.withColor(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              if (_interests.isNotEmpty) ...[
                SizedBox(height: 1.5.h),
                Wrap(
                  spacing: 2.w,
                  runSpacing: 1.h,
                  children: _interests.asMap().entries.map((entry) {
                    return Chip(
                      label: Text(entry.value, style: AppTypography.body),
                      onDeleted: () => _removeInterest(entry.key),
                      deleteIcon: Icon(Iconsax.close_circle, size: 18.sp),
                      backgroundColor: AppColor.buttonbackgroundcolor
                          .withOpacity(0.1),
                    );
                  }).toList(),
                ),
              ],
              SizedBox(height: 2.5.h),

              // Social Links Section (Optional)
              Row(
                children: [
                  Icon(
                    Iconsax.global,
                    color: AppColor.buttonbackgroundcolor,
                    size: 18.sp,
                  ),
                  SizedBox(width: 2.w),
                  Text(
                    'Social Links (Optional)',
                    style: AppTypography.title.withColor(AppColor.headingtext),
                  ),
                ],
              ),
              _buildSocialLinkField(
                controller: _linkedinController,
                label: 'LinkedIn (Optional)',
                hint: 'https://linkedin.com/in/username',
              ),
              _buildSocialLinkField(
                controller: _facebookController,
                label: 'Facebook (Optional)',
                hint: 'https://facebook.com/username',
              ),
              _buildSocialLinkField(
                controller: _instagramController,
                label: 'Instagram (Optional)',
                hint: 'https://instagram.com/username',
              ),
              _buildSocialLinkField(
                controller: _websiteController,
                label: 'Website (Optional)',
                hint: 'https://yourwebsite.com',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBasicField(
    TextEditingController controller,
    String label,
    String hint,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: 2.5.h),
      child: CustomTextField(controller: controller, label: label, hint: hint),
    );
  }

  Color _getAvatarBackgroundColor(String name) {
    return AppColor.buttonbackgroundcolor;
  }

  Widget _buildDefaultAvatar() {
    final name = _firstNameController.text.isNotEmpty 
        ? _firstNameController.text 
        : widget.profile.fullName;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    
    return Container(
      color: _getAvatarBackgroundColor(name),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: 4.5.h,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _buildSocialLinkField({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return Column(
      children: [
        CustomTextField(
          controller: controller,
          label: label,
          hint: hint,
          keyboardType: TextInputType.url,
          validator: (value) {
            if (value != null && value.trim().isNotEmpty) {
              if (!value.trim().startsWith('http://') &&
                  !value.trim().startsWith('https://')) {
                return 'Please enter a valid URL';
              }
            }
            return null;
          },
        ),
        SizedBox(height: 2.h),
      ],
    );
  }

  Widget _buildGenderOption(String label, String value) {
    final isSelected = _selectedGender == value;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedGender = value;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 1.2.h, horizontal: 2.w),
          child: Row(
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
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              SizedBox(width: 2.w),
              Expanded(
                child: Text(
                  label,
                  style: isSelected
                      ? AppTypography.body.semiBold.withColor(
                          AppColor.buttonbackgroundcolor,
                        )
                      : AppTypography.body.medium.withColor(Colors.black87),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
