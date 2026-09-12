import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_business_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_images_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_basic_info_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_experience_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_skills_interests_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_social_links_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_professional_goals_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_intro_video_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_section_scaffold.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/profile_settings_hub.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/data/models/category_model.dart';
import 'package:unity/features/auth/presentation/widgets/business_info_step.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:video_player/video_player.dart';

class EditProfileForm extends StatefulWidget {
  final UserProfile profile;
  final int? initialSection;

  const EditProfileForm({
    super.key,
    required this.profile,
    this.initialSection,
  });

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _companyNameController;
  late TextEditingController _designationController;
  late TextEditingController _aboutController;
  late TextEditingController _experienceYearsController;
  late TextEditingController _experienceSummaryController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _countryController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _preferredLanguageController;
  String _phoneCountryCode = '+91';
  late TextEditingController _linkedinController;
  late TextEditingController _facebookController;
  late TextEditingController _instagramController;
  late TextEditingController _websiteController;

  // New Business Controllers
  late TextEditingController _businessTypeController;
  late TextEditingController _businessSubCategoryController;
  late TextEditingController _otherSubCategoryNameController;
  late TextEditingController _companyTypeController;
  late TextEditingController _yearOfEstablishmentController;
  late TextEditingController _annualRevenueRangeController;
  late TextEditingController _numberOfEmployeesController;
  late TextEditingController _gstNumberController;
  late TextEditingController _businessWebsiteController;
  late TextEditingController _superpowerController;
  late TextEditingController _productsServicesOfferedController;
  late TextEditingController _secondaryMobileController;
  late TextEditingController _preferredMeetingFormatController;
  late TextEditingController _twitterHandleController;
  late TextEditingController _youtubeChannelController;
  late TextEditingController _businessAddressController;
  late TextEditingController _businessPincodeController;
  late TextEditingController _businessCityController;
  late TextEditingController _businessStateController;
  late TextEditingController _businessCountryController;

  // Lists and Selections
  late List<String> _skills;
  late List<String> _interests;
  late List<String> _iCanHelpWith;
  late List<String> _iAmLookingFor;
  late List<String> _businessKeywords;
  late List<String> _industriesOfInterest;
  late List<String> _collaborationGoals;

  CategoryModel? _selectedMainCategory;
  CategoryModel? _selectedLevel4Category;
  List<CategoryModel> _mainCategories = [];
  List<CategoryModel> _level4Categories = [];
  bool _isLoadingLevel4 = false;

  String? _selectedGender;
  String? _contactVisibility;
  DateTime? _selectedDate;
  DateTime? _selectedAnniversaryDate;

  // Toggles
  bool _willingToMentor = false;
  bool _openToCrossCityCollaboration = false;
  bool _openToSpeakingAtEvents = false;
  bool _isSavingFromHub = false;

  // Image State
  File? _selectedProfileImage;
  File? _selectedCoverImage;
  String? _selectedDefaultCoverUrl;
  String? _profilePhotoId;
  String? _coverPhotoId;
  String? _introVideoId;
  List<ProfileMediaEntity> _media = [];

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialCategories();
      if (widget.initialSection != null) {
        _openInitialSection(widget.initialSection!);
      }
    });
  }

  Future<void> _loadInitialCategories() async {
    if (!mounted) return;
    final registerBloc = context.read<RegisterBloc>();

    // Fetch main categories
    registerBloc.add(const FetchMainCategories());
    final mainResult = await registerBloc.getMainCategoriesUseCase();
    if (!mounted) return;

    debugPrint(
      "DEBUG: _loadInitialCategories mainResult.isSuccess = ${mainResult.isSuccess}",
    );
    if (!mainResult.isSuccess) {
      debugPrint(
        "DEBUG: _loadInitialCategories error = ${mainResult.errorFailure}",
      );
    } else {
      debugPrint(
        "DEBUG: _loadInitialCategories length = ${mainResult.successData?.length}",
      );
    }

    if (mainResult.isSuccess && mainResult.successData != null) {
      final mainCategories = mainResult.successData!;
      setState(() {
        _mainCategories = mainCategories;
      });

      String normalize(String s) {
        return s
            .replaceAll('&amp;', '&')
            .replaceAll(' and ', ' & ')
            .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
            .toLowerCase();
      }

      // Step 1: Match main category by ID
      CategoryModel? matchedMain;
      final initialMainIdStr = widget.profile.mainBusinessCategoryId;
      if (initialMainIdStr != null && initialMainIdStr.isNotEmpty) {
        final initialMainId = int.tryParse(initialMainIdStr);
        if (initialMainId != null) {
          matchedMain = mainCategories.firstWhere(
            (c) => c.id == initialMainId,
            orElse: () => CategoryModel(id: -1, name: ''),
          );
        }
      }

      // Step 2: Match main category by normalized name
      if (matchedMain == null || matchedMain.id == -1) {
        final initialMainName = widget.profile.businessType?.trim();
        if (initialMainName != null && initialMainName.isNotEmpty) {
          final normMain = normalize(initialMainName);
          matchedMain = mainCategories.firstWhere(
            (c) => normalize(c.name) == normMain,
            orElse: () => CategoryModel(id: -1, name: ''),
          );
        }
      }

      // Step 3: Reverse Subcategory Lookup if main is still not matched
      if (matchedMain == null || matchedMain.id == -1) {
        final initialSubIdStr = widget.profile.businessCategoryId;
        final initialSubName = widget.profile.businessSubCategory?.trim();
        final initialSubId = initialSubIdStr != null
            ? int.tryParse(initialSubIdStr)
            : null;
        final normSub = initialSubName != null
            ? normalize(initialSubName)
            : null;

        if (initialSubId != null || normSub != null) {
          for (final mainCat in mainCategories) {
            final subResult = await registerBloc.getSubCategoriesUseCase(
              mainCat.id,
            );
            if (!mounted) return;
            if (subResult.isSuccess && subResult.successData != null) {
              final subs = subResult.successData!;
              final foundSub = subs.firstWhere(
                (s) =>
                    (initialSubId != null && s.id == initialSubId) ||
                    (normSub != null && normalize(s.name) == normSub),
                orElse: () => CategoryModel(id: -1, name: ''),
              );
              if (foundSub.id != -1) {
                matchedMain = mainCat;
                setState(() {
                  _selectedMainCategory = mainCat;
                  _businessTypeController.text = mainCat.name;
                  _level4Categories = subs;
                  _selectedLevel4Category = foundSub;
                  _businessSubCategoryController.text = foundSub.name;
                });
                break;
              }
            }
          }
        }
      }

      // If matched in Step 1 or Step 2, load subcategories now
      if (matchedMain != null &&
          matchedMain.id != -1 &&
          _selectedLevel4Category == null) {
        final mainCat = matchedMain;
        setState(() {
          _selectedMainCategory = mainCat;
          _businessTypeController.text = mainCat.name;
        });

        // Now load level 4 (subcategories) for this matched main category
        setState(() {
          _isLoadingLevel4 = true;
        });
        final subResult = await registerBloc.getSubCategoriesUseCase(
          mainCat.id,
        );
        if (!mounted) return;

        if (subResult.isSuccess && subResult.successData != null) {
          setState(() {
            _level4Categories = subResult.successData!;
            _isLoadingLevel4 = false;
          });

          // Try matching initial subcategory
          final initialSubIdStr = widget.profile.businessCategoryId;
          final initialSubName = widget.profile.businessSubCategory?.trim();
          final initialSubId = initialSubIdStr != null
              ? int.tryParse(initialSubIdStr)
              : null;
          final normSub = initialSubName != null
              ? normalize(initialSubName)
              : null;

          CategoryModel? matchedSub;
          if (initialSubId != null || normSub != null) {
            matchedSub = _level4Categories.firstWhere(
              (c) =>
                  (initialSubId != null && c.id == initialSubId) ||
                  (normSub != null && normalize(c.name) == normSub),
              orElse: () => CategoryModel(id: -1, name: ''),
            );
          }

          if (matchedSub != null && matchedSub.id != -1) {
            final sub = matchedSub;
            setState(() {
              _selectedLevel4Category = sub;
              _businessSubCategoryController.text = sub.name;
            });
          }
        } else {
          setState(() {
            _isLoadingLevel4 = false;
          });
        }
      }
    }
  }

  Future<void> _fetchLevel4CategoriesForMain(
    int mainCategoryId, [
    void Function(VoidCallback)? setStateRoute,
  ]) async {
    final registerBloc = context.read<RegisterBloc>();
    void updateState(VoidCallback fn) {
      if (setStateRoute != null) {
        setStateRoute(fn);
      }
      setState(fn);
    }

    updateState(() {
      _isLoadingLevel4 = true;
      _selectedLevel4Category = null;
      _businessSubCategoryController.clear();
      _level4Categories = [];
    });

    try {
      final result = await registerBloc.getSubCategoriesUseCase(mainCategoryId);
      if (!mounted) return;

      debugPrint(
        "DEBUG: _fetchLevel4CategoriesForMain isSuccess = ${result.isSuccess}",
      );
      if (!result.isSuccess) {
        debugPrint(
          "DEBUG: _fetchLevel4CategoriesForMain error = ${result.errorFailure}",
        );
      } else {
        debugPrint(
          "DEBUG: _fetchLevel4CategoriesForMain length = ${result.successData?.length}",
        );
        for (var c in result.successData ?? []) {
          debugPrint("DEBUG: sub-category: ID = ${c.id}, Name = ${c.name}");
        }
      }

      if (result.isSuccess && result.successData != null) {
        final fetched = result.successData!;
        final hasOther = fetched.any(
          (c) =>
              c.name.trim().toLowerCase() == 'other' ||
              c.name.trim().toLowerCase() == 'others',
        );
        final list = List<CategoryModel>.from(fetched);
        if (!hasOther) {
          list.add(CategoryModel(id: -1, name: 'Other'));
        }
        updateState(() {
          _level4Categories = list;
          _isLoadingLevel4 = false;
        });
      } else {
        updateState(() {
          _isLoadingLevel4 = false;
        });
      }
    } catch (e) {
      if (mounted) {
        updateState(() {
          _isLoadingLevel4 = false;
        });
      }
    }
  }

  void _showSearchableSelectionBottomSheet({
    required String title,
    required bool isSubCategory,
    required List<CategoryModel> items,
    required void Function(CategoryModel) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SearchBottomSheet(
          title: title,
          isSubCategory: isSubCategory,
          items: items,
          onSelected: onSelected,
        );
      },
    );
  }

  void _openInitialSection(int section) {
    switch (section) {
      case 0:
        _openPersonalDetails(context);
        break;
      case 1:
        _openWorkDetails(context);
        break;
      case 2:
        _openManageInterests(context);
        break;
      case 3:
        _openManagePrivacy(context);
        break;
    }
  }

  void _initControllers() {
    final p = widget.profile;
    _firstNameController = TextEditingController(text: p.firstName);
    _lastNameController = TextEditingController(text: p.lastName);
    _companyNameController = TextEditingController(text: p.companyName);
    _designationController = TextEditingController(text: p.designation);
    _aboutController = TextEditingController(text: p.about);
    _experienceYearsController = TextEditingController(
      text: p.experienceYears?.toString() ?? '',
    );
    _experienceSummaryController = TextEditingController(
      text: p.experienceSummary,
    );
    _cityController = TextEditingController(text: p.city ?? p.location);
    _stateController = TextEditingController(text: p.state);
    _countryController = TextEditingController(text: p.country);
    String initialPhone = p.phone ?? '';
    _phoneController = TextEditingController(text: initialPhone);
    if (initialPhone.isEmpty) {
      AuthStorage().getUserPhone().then((stored) {
        if (stored != null &&
            stored.isNotEmpty &&
            mounted &&
            _phoneController.text.isEmpty) {
          _phoneController.text = stored;
        }
      });
    }
    _emailController = TextEditingController(text: p.email);
    _preferredLanguageController = TextEditingController(
      text: p.preferredLanguage,
    );
    _linkedinController = TextEditingController(
      text: p.socialLinks?.linkedin ?? p.linkedinProfile,
    );
    _facebookController = TextEditingController(
      text: p.socialLinks?.facebook ?? p.facebookProfile,
    );
    _instagramController = TextEditingController(
      text: p.socialLinks?.instagram ?? p.instagramHandle,
    );
    _websiteController = TextEditingController(
      text: p.socialLinks?.website ?? p.otherWebsite,
    );

    _businessTypeController = TextEditingController(text: p.businessType);
    _businessSubCategoryController = TextEditingController(
      text: p.businessSubCategory,
    );
    _otherSubCategoryNameController = TextEditingController(
      text: p.businessSubCategory,
    );
    _companyTypeController = TextEditingController(text: p.companyType);
    _yearOfEstablishmentController = TextEditingController(
      text: p.yearOfEstablishment?.toString() ?? '',
    );
    _annualRevenueRangeController = TextEditingController(
      text: p.annualRevenueRange,
    );
    _numberOfEmployeesController = TextEditingController(
      text: p.numberOfEmployees,
    );
    _gstNumberController = TextEditingController(text: p.gstNumber);
    _businessWebsiteController = TextEditingController(text: p.businessWebsite);
    _superpowerController = TextEditingController(text: p.superpower);
    _productsServicesOfferedController = TextEditingController(
      text: p.productsServicesOffered,
    );
    _secondaryMobileController = TextEditingController(text: p.secondaryMobile);
    _preferredMeetingFormatController = TextEditingController(
      text: p.preferredMeetingFormat,
    );
    _twitterHandleController = TextEditingController(text: p.twitterHandle);
    _youtubeChannelController = TextEditingController(text: p.youtubeChannel);
    _businessAddressController = TextEditingController(text: p.businessAddress);
    _businessPincodeController = TextEditingController(text: p.businessPincode);
    _businessCityController = TextEditingController(text: p.businessCity);
    _businessStateController = TextEditingController(text: p.businessState);
    _businessCountryController = TextEditingController(text: p.businessCountry);

    _skills = List.from(p.skills);
    _interests = List.from(p.interests);
    _iCanHelpWith = List.from(p.iCanHelpWith);
    _iAmLookingFor = List.from(p.iAmLookingFor);
    _businessKeywords = List.from(p.businessKeywords);
    _industriesOfInterest = List.from(p.industriesOfInterest);
    _collaborationGoals = List.from(p.collaborationGoals);

    _selectedGender = p.gender;
    _contactVisibility = p.contactVisibility;
    _selectedDate = p.dob;
    _selectedAnniversaryDate = p.anniversaryDate;

    _willingToMentor = p.willingToMentor;
    _openToCrossCityCollaboration = p.openToCrossCityCollaboration;
    _openToSpeakingAtEvents = p.openToSpeakingAtEvents;

    debugPrint('''
-----------------------------------------------------------
[EditProfileForm] Initialized Fields with Profile Data:
ID: ${p.id}
Name: ${p.fullName} (${p.firstName} ${p.lastName})
Email: ${p.email} | Phone: ${p.phone}
Company: ${p.companyName} | Designation: ${p.designation}
Business Type (Main Category): ${p.businessType}
Main Business Category ID: ${p.mainBusinessCategoryId}
Business Category ID: ${p.businessCategoryId}
Business Sub Category: ${p.businessSubCategory}
Location: ${p.city}, ${p.state}, ${p.country}
DOB: ${p.dob} | Gender: ${p.gender}
-----------------------------------------------------------
''');

    _profilePhotoId = p.profilePhotoId;
    _coverPhotoId = p.coverPhotoId;

    final videoMedia = p.media.firstWhere(
      (m) => m.type == 'video',
      orElse: () => const ProfileMediaEntity(id: '', url: '', type: 'video'),
    );
    _introVideoId =
        p.introVideoId ??
        (videoMedia.id.isNotEmpty
            ? videoMedia.id
            : (videoMedia.url.isNotEmpty ? videoMedia.url : null));
    if (_introVideoId == null || _introVideoId!.isEmpty) {
      SharedPreferences.getInstance().then((prefs) {
        final localId = prefs.getString('my_saved_intro_video_id');
        final localUrl = prefs.getString('my_saved_intro_video_url');
        if (mounted && (_introVideoId == null || _introVideoId!.isEmpty)) {
          if (localId != null && localId.isNotEmpty) {
            setState(() {
              _introVideoId = localId;
            });
          } else if (localUrl != null && localUrl.isNotEmpty) {
            setState(() {
              _introVideoId = localUrl;
            });
          }
        }
      });
    }
    _media = List.from(p.media);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _companyNameController.dispose();
    _designationController.dispose();
    _aboutController.dispose();
    _experienceYearsController.dispose();
    _experienceSummaryController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _preferredLanguageController.dispose();
    _linkedinController.dispose();
    _facebookController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    _businessTypeController.dispose();
    _businessSubCategoryController.dispose();
    _otherSubCategoryNameController.dispose();
    _companyTypeController.dispose();
    _yearOfEstablishmentController.dispose();
    _annualRevenueRangeController.dispose();
    _numberOfEmployeesController.dispose();
    _gstNumberController.dispose();
    _businessWebsiteController.dispose();
    _superpowerController.dispose();
    _productsServicesOfferedController.dispose();
    _secondaryMobileController.dispose();
    _preferredMeetingFormatController.dispose();
    _twitterHandleController.dispose();
    _youtubeChannelController.dispose();
    _businessAddressController.dispose();
    _businessPincodeController.dispose();
    _businessCityController.dispose();
    _businessStateController.dispose();
    _businessCountryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source, {required bool isProfile}) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      aspectRatio: isProfile
          ? const CropAspectRatio(ratioX: 1, ratioY: 1)
          : const CropAspectRatio(ratioX: 16, ratioY: 4),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Image',
          toolbarColor: AppColor.buttonbackgroundcolor,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: isProfile
              ? CropAspectRatioPreset.square
              : CropAspectRatioPreset.ratio16x9,
          lockAspectRatio: true,
        ),
        IOSUiSettings(title: 'Crop Image'),
      ],
    );

    if (croppedFile != null) {
      final file = File(croppedFile.path);
      setState(() {
        if (isProfile) {
          _selectedProfileImage = file;
          _profilePhotoId = null;
        } else {
          _selectedCoverImage = file;
          _selectedDefaultCoverUrl = null;
          _coverPhotoId = null;
        }
      });
      if (mounted) {
        context.read<EditProfileBloc>().add(
          UploadImageEvent(file: file, isProfilePhoto: isProfile),
        );
      }
    }
  }

  Future<void> _pickIntroVideo() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('30-Sec Intro Video', style: AppTypography.titleSmall.bold),
              const SizedBox(height: 6),
              Text(
                'Record or select a video up to 30 seconds to showcase on your profile',
                textAlign: TextAlign.center,
                style: AppTypography.labelSmall.withColor(Colors.grey[600]!),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColor.buttonbackgroundcolor.withValues(
                      alpha: 0.1,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.videocam_rounded,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                ),
                title: const Text(
                  'Record Video (Camera)',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Record a short intro (max 30s)'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.video_library_rounded,
                    color: Colors.blue,
                  ),
                ),
                title: const Text(
                  'Choose from Gallery',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Select a video from your gallery (max 30s)',
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    final XFile? file = await _picker.pickVideo(
      source: source,
      maxDuration: const Duration(seconds: 30),
    );

    if (file != null) {
      final File videoFile = File(file.path);
      final int sizeInBytes = await videoFile.length();
      final double sizeInMb = sizeInBytes / (1024 * 1024);

      if (mounted) {
        _showPreUploadPreviewDialog(videoFile, sizeInMb);
      }
    }
  }

  void _showPreUploadPreviewDialog(File videoFile, double sizeInMb) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Preview Intro Video',
                        style: AppTypography.h3.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${sizeInMb.toStringAsFixed(1)} MB • Max 30s',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: _LocalVideoPreviewPlayer(videoFile: videoFile),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          _pickIntroVideo();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Retake'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          if (mounted) {
                            context.read<EditProfileBloc>().add(
                              UploadVideoEvent(file: videoFile),
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.cloud_upload_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        label: const Text(
                          'Upload Video',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2C3278),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }

    final rawPhone = _phoneController.text.trim();
    String phoneToSubmit = '';
    if (rawPhone.isNotEmpty) {
      if (rawPhone.startsWith('+')) {
        phoneToSubmit = rawPhone;
      } else {
        phoneToSubmit = '$_phoneCountryCode$rawPhone';
      }
    }
    AuthStorage().saveUserPhone(phoneToSubmit);

    debugPrint('''
-----------------------------------------------------------
[EditProfileForm] Submitting Updated Profile:
First Name: ${_firstNameController.text.trim()}
Last Name: ${_lastNameController.text.trim()}
Company Name: ${_companyNameController.text.trim()}
Designation: ${_designationController.text.trim()}
Phone: $phoneToSubmit
City: ${_cityController.text.trim()}
State: ${_stateController.text.trim()}
Country: ${_countryController.text.trim()}
Selected Main Category: ${_selectedMainCategory?.name} (ID: ${_selectedMainCategory?.id})
Selected Sub Category: ${_selectedLevel4Category?.name} (ID: ${_selectedLevel4Category?.id})
Selected Gender: $_selectedGender
Selected DOB: $_selectedDate
-----------------------------------------------------------
''');

    debugPrint('🚀 [EditProfileForm] Dispatching SubmitProfileEvent with collaborationGoals: $_collaborationGoals');

    context.read<EditProfileBloc>().add(
      SubmitProfileEvent(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        companyName: _companyNameController.text.trim(),
        designation: _designationController.text.trim(),
        about: _aboutController.text.trim(),
        gender: _selectedGender,
        dob: _selectedDate,
        anniversaryDate: _selectedAnniversaryDate,
        experienceYears: int.tryParse(_experienceYearsController.text) ?? 0,
        experienceSummary: _experienceSummaryController.text.trim(),
        city: _cityController.text.trim(),
        phone: phoneToSubmit,
        skills: _skills,
        interests: _interests,
        linkedin: _linkedinController.text.trim(),
        facebook: _facebookController.text.trim(),
        instagram: _instagramController.text.trim(),
        website: _websiteController.text.trim(),
        profilePhotoId: _profilePhotoId,
        coverPhotoId: _coverPhotoId,
        introVideoId: _introVideoId,

        // New fields
        businessType: _businessTypeController.text.trim(),
        state: _stateController.text.trim(),
        country: _countryController.text.trim(),
        preferredLanguage: _preferredLanguageController.text.trim(),
        businessSubCategory:
            (_selectedLevel4Category != null &&
                (_selectedLevel4Category!.name.trim().toLowerCase() ==
                        'other' ||
                    _selectedLevel4Category!.name.trim().toLowerCase() ==
                        'others' ||
                    _selectedLevel4Category!.id == -1))
            ? _otherSubCategoryNameController.text.trim()
            : _businessSubCategoryController.text.trim(),
        mainBusinessCategoryId: _selectedMainCategory?.id.toString(),
        businessCategoryId: _selectedLevel4Category?.id.toString(),
        companyType: _companyTypeController.text.trim(),
        yearOfEstablishment: int.tryParse(_yearOfEstablishmentController.text),
        annualRevenueRange: _annualRevenueRangeController.text.trim(),
        numberOfEmployees: _numberOfEmployeesController.text.trim(),
        gstNumber: _gstNumberController.text.trim(),
        businessWebsite: _businessWebsiteController.text.trim(),
        superpower: _superpowerController.text.trim(),
        iCanHelpWith: _iCanHelpWith,
        iAmLookingFor: _iAmLookingFor,
        businessKeywords: _businessKeywords,
        productsServicesOffered: _productsServicesOfferedController.text.trim(),
        secondaryMobile: _secondaryMobileController.text.trim(),
        linkedinProfile: _linkedinController.text.trim(),
        instagramHandle: _instagramController.text.trim(),
        twitterHandle: _twitterHandleController.text.trim(),
        facebookProfile: _facebookController.text.trim(),
        youtubeChannel: _youtubeChannelController.text.trim(),
        otherWebsite: _websiteController.text.trim(),
        contactVisibility: (_contactVisibility == 'connections')
            ? 'connected_only'
            : (_contactVisibility ?? 'everyone'),
        businessAddress: _businessAddressController.text.trim(),
        businessCity: _businessCityController.text.trim(),
        businessState: _businessStateController.text.trim(),
        businessPincode: _businessPincodeController.text.trim(),
        businessCountry: _businessCountryController.text.trim(),
        googleMapsLatitude: widget.profile.googleMapsLatitude,
        googleMapsLongitude: widget.profile.googleMapsLongitude,
        industriesOfInterest: _industriesOfInterest,
        collaborationGoals: _collaborationGoals,
        preferredMeetingFormat: _preferredMeetingFormatController.text.trim(),
        willingToMentor: _willingToMentor,
        openToCrossCityCollaboration: _openToCrossCityCollaboration,
        openToSpeakingAtEvents: _openToSpeakingAtEvents,
        media: [
          ..._media.where((m) => m.type != 'video'),
          if (_introVideoId != null && _introVideoId!.isNotEmpty)
            ProfileMediaEntity(
              id: _introVideoId!,
              url: _introVideoId!.startsWith('http') ? _introVideoId! : '',
              type: 'video',
            ),
        ],
      ),
    );
  }

  Future<void> _checkAndClaimProfileCompletionCoins(
    BuildContext context,
  ) async {
    final pct = _profileCompletionPercentage();
    if (pct == 100) {
      final prefs = await SharedPreferences.getInstance();
      final claimKey = 'profile_coin_claimed_${widget.profile.id}';
      final alreadyClaimed = prefs.getBool(claimKey) ?? false;
      if (!alreadyClaimed) {
        try {
          final coinService = CoinService();
          final claimResult = await coinService.submitCoinClaim(
            activityCode: 'complete_profile',
            fields: {},
          );
          if (claimResult['success'] == true) {
            await prefs.setBool(claimKey, true);
            if (!context.mounted) return;
            await CoinNotificationDialog.show(
              context,
              coinsEarned: 1000,
              message: 'Profile completed successfully!',
              activityName: 'Complete Profile',
              isManual: true,
            );
            if (!context.mounted) return;
            context.read<CoinBloc>().add(
              const RefreshCoinsEvent(isSilent: true),
            );
          }
        } catch (e) {
          debugPrint('Error claiming profile completion coin: $e');
        }
      }
    }
  }

  int _personalCompletionPercentage() {
    int completed = 0;
    final showGender = AppEnvironment.product == Product.peers ||
        AppEnvironment.product == Product.greenpreneur;
    final total = showGender ? 14 : 13;
    if (_firstNameController.text.trim().isNotEmpty) completed++;
    if (_lastNameController.text.trim().isNotEmpty) completed++;
    if (_companyNameController.text.trim().isNotEmpty) completed++;
    if (_designationController.text.trim().isNotEmpty) completed++;
    if (_aboutController.text.trim().isNotEmpty) completed++;
    if (_cityController.text.trim().isNotEmpty) completed++;
    if (_stateController.text.trim().isNotEmpty) completed++;
    if (_countryController.text.trim().isNotEmpty) completed++;
    if (_phoneController.text.trim().isNotEmpty) completed++;
    if (showGender && _selectedGender != null && _selectedGender!.isNotEmpty) {
      completed++;
    }
    final years = int.tryParse(_experienceYearsController.text.trim());
    if (years != null) completed++;
    if (_experienceSummaryController.text.trim().isNotEmpty) completed++;
    if (_selectedDate != null) completed++;
    if (_introVideoId != null ||
        (_media.isNotEmpty && _media.any((m) => m.type == 'video'))) {
      completed++;
    }
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _businessCompletionPercentage() {
    int completed = 0;
    const total = 19;
    if (_businessTypeController.text.trim().isNotEmpty) completed++;
    if (_businessSubCategoryController.text.trim().isNotEmpty) completed++;
    if (_companyTypeController.text.trim().isNotEmpty) completed++;
    if (_yearOfEstablishmentController.text.trim().isNotEmpty) completed++;
    if (_annualRevenueRangeController.text.trim().isNotEmpty) completed++;
    if (_numberOfEmployeesController.text.trim().isNotEmpty) completed++;
    if (_gstNumberController.text.trim().isNotEmpty) completed++;
    if (_businessWebsiteController.text.trim().isNotEmpty) completed++;
    if (_businessAddressController.text.trim().isNotEmpty) completed++;
    if (_businessPincodeController.text.trim().isNotEmpty) completed++;
    if (_secondaryMobileController.text.trim().isNotEmpty) completed++;
    if (_superpowerController.text.trim().isNotEmpty) completed++;
    if (_productsServicesOfferedController.text.trim().isNotEmpty) completed++;
    if (_preferredMeetingFormatController.text.trim().isNotEmpty) completed++;
    if (_iCanHelpWith.isNotEmpty) completed++;
    if (_iAmLookingFor.isNotEmpty) completed++;
    if (_businessKeywords.isNotEmpty) completed++;
    if (_industriesOfInterest.isNotEmpty) completed++;
    if (_collaborationGoals.isNotEmpty) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _interestsCompletionPercentage() {
    int completed = 0;
    const total = 2;
    if (_skills.isNotEmpty) completed++;
    if (_interests.isNotEmpty) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _privacyCompletionPercentage() {
    int completed = 0;
    const total = 6;
    if (_linkedinController.text.trim().isNotEmpty) completed++;
    if (_facebookController.text.trim().isNotEmpty) completed++;
    if (_instagramController.text.trim().isNotEmpty) completed++;
    if (_twitterHandleController.text.trim().isNotEmpty) completed++;
    if (_youtubeChannelController.text.trim().isNotEmpty) completed++;
    if (_websiteController.text.trim().isNotEmpty) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  int _contactVisibilityPercentage() {
    return (_contactVisibility != null && _contactVisibility!.isNotEmpty)
        ? 100
        : 0;
  }

  int _profileCompletionPercentage() {
    final p1 = _personalCompletionPercentage();
    final p2 = _businessCompletionPercentage();
    final p3 = _interestsCompletionPercentage();
    final p4 = _privacyCompletionPercentage();
    final p5 = _contactVisibilityPercentage();
    return ((p1 + p2 + p3 + p4 + p5) / 5).round().clamp(0, 100);
  }

  Future<void> _launchExternalUrl(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) AppSnackBar.showError(context, 'Could not open link');
    }
  }

  Future<void> _openPersonalDetails(BuildContext context) async {
    final bloc = context.read<EditProfileBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: bloc,
          child: EditProfileSectionScaffold(
            title: 'Personal Details',
            bottomBar: _buildBottomBar(),
            child: BlocBuilder<EditProfileBloc, EditProfileState>(
              builder: (context, state) {
                final isUploadingProfile =
                    state is ImageUploading && state.isProfilePhoto;
                final isUploadingCover =
                    state is ImageUploading && !state.isProfilePhoto;
                final isUploadingVideo = state is VideoUploading;
                return StatefulBuilder(
                  builder: (context, setStateRoute) {
                    return Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          16.0,
                          8.0,
                          16.0,
                          96.0,
                        ),
                        child: Column(
                          children: [
                            EditProfileImagesSection(
                              selectedProfileImage: _selectedProfileImage,
                              profilePhotoUrl: widget.profile.avatar,
                              selectedCoverImage: _selectedCoverImage,
                              coverPhotoUrl: widget.profile.coverPhotoId,
                              selectedDefaultCoverUrl: _selectedDefaultCoverUrl,
                              isUploadingProfile: isUploadingProfile,
                              isUploadingCover: isUploadingCover,
                              onPickProfileImage: () =>
                                  _showSourceDialog(isProfile: true),
                              onPickCoverImage: () =>
                                  _showSourceDialog(isProfile: false),
                            ),
                            const SizedBox(height: 32.0),
                            EditProfileBasicInfoSection(
                              firstNameController: _firstNameController,
                              lastNameController: _lastNameController,
                              emailController: _emailController,
                              companyNameController: _companyNameController,
                              designationController: _designationController,
                              aboutController: _aboutController,
                              cityController: _cityController,
                              stateController: _stateController,
                              countryController: _countryController,
                              phoneController: _phoneController,
                              languageController: _preferredLanguageController,
                              initialPhoneCountryCode: _phoneCountryCode,
                              onPhoneCountryCodeChanged: (code) => setState(() {
                                _phoneCountryCode = code;
                              }),
                              selectedGender: _selectedGender,
                              onGenderChanged: (v) => setStateRoute(() {
                                setState(
                                  () => _selectedGender = v.isEmpty ? null : v,
                                );
                              }),
                            ),
                            const SizedBox(height: 32.0),
                            EditProfileExperienceSection(
                              yearsController: _experienceYearsController,
                              summaryController: _experienceSummaryController,
                              selectedDate: _selectedDate,
                              onSelectDate: () =>
                                  _selectDate(context).then((_) {
                                    setStateRoute(() {});
                                  }),
                              onClearDate: () => setStateRoute(() {
                                setState(() {
                                  _selectedDate = null;
                                });
                              }),
                              selectedAnniversaryDate: _selectedAnniversaryDate,
                              onSelectAnniversaryDate: () =>
                                  _selectAnniversaryDate(context).then((_) {
                                    setStateRoute(() {});
                                  }),
                              onClearAnniversaryDate: () => setStateRoute(() {
                                setState(() {
                                  _selectedAnniversaryDate = null;
                                });
                              }),
                            ),
                            const SizedBox(height: 32.0),
                            EditProfileIntroVideoSection(
                              introVideoId: _introVideoId,
                              isUploading: isUploadingVideo,
                              onPickVideo: () => _pickIntroVideo().then((_) {
                                setStateRoute(() {});
                              }),
                              onRemoveVideo: () => setStateRoute(() {
                                setState(() {
                                  _introVideoId = null;
                                });
                              }),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openWorkDetails(BuildContext context) async {
    final bloc = context.read<EditProfileBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: bloc,
          child: EditProfileSectionScaffold(
            title: 'Business Info',
            bottomBar: _buildBottomBar(),
            child: StatefulBuilder(
              builder: (context, setStateRoute) {
                return Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 96.0),
                    child: Column(
                      children: [
                        EditProfileBusinessSection(
                          businessTypeController: _businessTypeController,
                          businessSubCategoryController:
                              _businessSubCategoryController,
                          otherSubCategoryNameController:
                              _otherSubCategoryNameController,
                          companyTypeController: _companyTypeController,
                          yearOfEstablishmentController:
                              _yearOfEstablishmentController,
                          annualRevenueRangeController:
                              _annualRevenueRangeController,
                          numberOfEmployeesController:
                              _numberOfEmployeesController,
                          gstNumberController: _gstNumberController,
                          businessWebsiteController: _businessWebsiteController,
                          businessAddressController: _businessAddressController,
                          businessPincodeController: _businessPincodeController,
                          secondaryMobileController: _secondaryMobileController,
                          selectedMainCategory: _selectedMainCategory,
                          selectedSubCategory: _selectedLevel4Category,
                          isLoadingSubCategories: _isLoadingLevel4,
                          onTapMainCategory: () {
                            final registerBloc = context.read<RegisterBloc>();
                            final itemsToUse = _mainCategories.isNotEmpty
                                ? _mainCategories
                                : registerBloc.state.mainCategories;
                            _showSearchableSelectionBottomSheet(
                              title: 'Select Main Business Category',
                              isSubCategory: false,
                              items: itemsToUse,
                              onSelected: (category) {
                                setStateRoute(() {
                                  setState(() {
                                    _selectedMainCategory = category;
                                    _businessTypeController.text =
                                        category.name;
                                  });
                                });
                                _fetchLevel4CategoriesForMain(
                                  category.id,
                                  setStateRoute,
                                );
                              },
                            );
                          },
                          onTapSubCategory: () {
                            _showSearchableSelectionBottomSheet(
                              title: 'Select Sub Business Category',
                              isSubCategory: true,
                              items: _level4Categories,
                              onSelected: (category) {
                                final isOther =
                                    category.name.trim().toLowerCase() ==
                                        'other' ||
                                    category.name.trim().toLowerCase() ==
                                        'others' ||
                                    category.id == -1;
                                setStateRoute(() {
                                  setState(() {
                                    _selectedLevel4Category = category;
                                    _businessSubCategoryController.text =
                                        category.name;
                                    if (isOther) {
                                      _otherSubCategoryNameController.clear();
                                    }
                                  });
                                });
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 32.0),
                        EditProfileProfessionalGoalsSection(
                          superpowerController: _superpowerController,
                          productsServicesOfferedController:
                              _productsServicesOfferedController,
                          preferredMeetingFormatController:
                              _preferredMeetingFormatController,
                          iCanHelpWith: _iCanHelpWith,
                          iAmLookingFor: _iAmLookingFor,
                          businessKeywords: _businessKeywords,
                          industriesOfInterest: _industriesOfInterest,
                          collaborationGoals: _collaborationGoals,
                          willingToMentor: _willingToMentor,
                          openToCrossCityCollaboration:
                              _openToCrossCityCollaboration,
                          openToSpeakingAtEvents: _openToSpeakingAtEvents,
                          onAddHelp: (s) => setStateRoute(() {
                            setState(() => _iCanHelpWith.add(s));
                          }),
                          onRemoveHelp: (i) => setStateRoute(() {
                            setState(() => _iCanHelpWith.removeAt(i));
                          }),
                          onSaveHelp: (list) => setStateRoute(() {
                            setState(() => _iCanHelpWith = List.from(list));
                          }),
                          onAddLookingFor: (s) => setStateRoute(() {
                            setState(() => _iAmLookingFor.add(s));
                          }),
                          onRemoveLookingFor: (i) => setStateRoute(() {
                            setState(() => _iAmLookingFor.removeAt(i));
                          }),
                          onSaveLookingFor: (list) => setStateRoute(() {
                            setState(() => _iAmLookingFor = List.from(list));
                          }),
                          onAddKeyword: (s) => setStateRoute(() {
                            setState(() => _businessKeywords.add(s));
                          }),
                          onRemoveKeyword: (i) => setStateRoute(() {
                            setState(() => _businessKeywords.removeAt(i));
                          }),
                          onSaveKeyword: (list) => setStateRoute(() {
                            setState(() => _businessKeywords = List.from(list));
                          }),
                          onAddIndustry: (s) => setStateRoute(() {
                            setState(() => _industriesOfInterest.add(s));
                          }),
                          onRemoveIndustry: (i) => setStateRoute(() {
                            setState(() => _industriesOfInterest.removeAt(i));
                          }),
                          onSaveIndustry: (list) => setStateRoute(() {
                            setState(() => _industriesOfInterest = List.from(list));
                          }),
                          onAddGoal: (s) => setStateRoute(() {
                            setState(() => _collaborationGoals.add(s));
                          }),
                          onRemoveGoal: (i) => setStateRoute(() {
                            setState(() => _collaborationGoals.removeAt(i));
                          }),
                          onSaveGoal: (list) => setStateRoute(() {
                            setState(() => _collaborationGoals = List.from(list));
                          }),
                          onWillingToMentorChanged: (v) => setStateRoute(() {
                            setState(() => _willingToMentor = v);
                          }),
                          onOpenToCrossCityChanged: (v) => setStateRoute(() {
                            setState(() => _openToCrossCityCollaboration = v);
                          }),
                          onOpenToSpeakingChanged: (v) => setStateRoute(() {
                            setState(() => _openToSpeakingAtEvents = v);
                          }),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openManageInterests(BuildContext context) async {
    final bloc = context.read<EditProfileBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: bloc,
          child: EditProfileSectionScaffold(
            title: 'Manage Interests',
            bottomBar: _buildBottomBar(),
            child: StatefulBuilder(
              builder: (context, setStateRoute) {
                return Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 96.0),
                    child: EditProfileSkillsInterestsSection(
                      skills: _skills,
                      interests: _interests,
                      onAddSkill: (s) => setStateRoute(() {
                        setState(() => _skills.add(s));
                      }),
                      onRemoveSkill: (i) => setStateRoute(() {
                        setState(() => _skills.removeAt(i));
                      }),
                      onAddInterest: (s) => setStateRoute(() {
                        setState(() => _interests.add(s));
                      }),
                      onRemoveInterest: (i) => setStateRoute(() {
                        setState(() => _interests.removeAt(i));
                      }),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openManagePrivacy(BuildContext context) async {
    final bloc = context.read<EditProfileBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: bloc,
          child: EditProfileSectionScaffold(
            title: 'Social Links',
            bottomBar: _buildBottomBar(),
            child: StatefulBuilder(
              builder: (context, setStateRoute) {
                return Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 96.0),
                    child: EditProfileSocialLinksSection(
                      linkedinController: _linkedinController,
                      facebookController: _facebookController,
                      instagramController: _instagramController,
                      twitterController: _twitterHandleController,
                      youtubeController: _youtubeChannelController,
                      websiteController: _websiteController,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  void _openContactVisibility(BuildContext context) {
    final options = [
      {'value': 'everyone', 'label': 'Everyone'},
      {'value': 'connected_only', 'label': 'Connected Only'},
      {'value': 'circle_only', 'label': 'Circle Only'},
      {'value': 'hidden', 'label': 'Hidden'},
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        String localVisibility = (_contactVisibility == 'connections')
            ? 'connected_only'
            : (_contactVisibility ?? 'everyone');
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contact Visibility',
                      style: AppTypography.headingMedium.copyWith(
                        color: AppColor.headingtext,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    Text(
                      'Controls who can see your contact information.',
                      style: AppTypography.body.withColor(Colors.grey),
                    ),
                    const SizedBox(height: 24.0),
                    RadioGroup<String>(
                      groupValue: localVisibility,
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _contactVisibility = v;
                          });
                          _isSavingFromHub = true;
                          Navigator.pop(context);
                          _submit();
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: options.map((option) {
                          return RadioListTile<String>(
                            value: option['value']!,
                            title: Text(
                              option['label']!,
                              style: AppTypography.body,
                            ),
                            contentPadding: EdgeInsets.zero,
                            activeColor: AppColor.buttonbackgroundcolor,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomBar() {
    return BlocBuilder<EditProfileBloc, EditProfileState>(
      builder: (context, state) {
        final isLoading = state is EditProfileSubmitting;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
            child: PrimaryPillButton(
              label: 'Save Changes',
              onPressed: isLoading ? null : _submit,
              isLoading: isLoading,
              backgroundColor: AppColor.buttonbackgroundcolor,
              borderRadius: 12.0,
              minWidth: double.infinity,
              height: 48.0,
              textStyle: AppTypography.titleSmall.semiBold.copyWith(
                color: Colors.white,
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSourceDialog({required bool isProfile}) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera, isProfile: isProfile);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery, isProfile: isProfile);
              },
            ),
            if (!isProfile)
              ListTile(
                leading: const Icon(Icons.image),
                title: const Text('Default Covers'),
                onTap: () {
                  Navigator.pop(context);
                  _showDefaultCoverSelection();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showDefaultCoverSelection() {
    final defaultCovers = [
      'https://peersunity.com/assets/covers/cover1.jpg',
      'https://peersunity.com/assets/covers/cover2.jpg',
      'https://peersunity.com/assets/covers/cover3.jpg',
    ];
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        height: 244.0,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Select Default Cover', style: AppTypography.titleSmall.bold),
            const SizedBox(height: 16.0),
            Expanded(
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: defaultCovers.length,
                itemBuilder: (context, index) => GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedDefaultCoverUrl = defaultCovers[index];
                      _selectedCoverImage = null;
                      _coverPhotoId = null;
                    });
                    context.read<EditProfileBloc>().add(
                      DownloadAndUploadImageEvent(
                        url: defaultCovers[index],
                        isProfilePhoto: false,
                      ),
                    );
                  },
                  child: Container(
                    width: 150.0,
                    margin: const EdgeInsets.only(right: 12.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.0),
                      image: DecorationImage(
                        image: NetworkImage(defaultCovers[index]),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectAnniversaryDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedAnniversaryDate ?? DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedAnniversaryDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EditProfileBloc, EditProfileState>(
      listener: (context, state) {
        if (state is EditProfileSuccess) {
          AppSnackBar.showSuccess(context, state.message);
          try {
            context.read<ProfileBloc>().add(
              const LoadProfileEvent(isOwnProfile: true),
            );
          } catch (_) {}
          _checkAndClaimProfileCompletionCoins(context).then((_) {
            if (context.mounted) {
              if (_isSavingFromHub) {
                _isSavingFromHub = false;
                return;
              }
              final nav = Navigator.of(context);
              final is100Percent = _profileCompletionPercentage() == 100;
              if (is100Percent) {
                if (nav.canPop()) nav.pop(true);
                if (nav.canPop()) nav.pop(true);
                if (nav.canPop()) nav.pop(true);
              } else {
                if (nav.canPop()) nav.pop(true);
                if (nav.canPop()) nav.pop(true);
              }
            }
          });
        } else if (state is EditProfileError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is ImageUploadSuccess) {
          setState(() {
            if (state.isProfilePhoto) {
              _profilePhotoId = state.fileId;
            } else {
              _coverPhotoId = state.fileId;
            }
          });
          AppSnackBar.showSuccess(context, 'Image uploaded successfully');
        } else if (state is ImageUploadError) {
          AppSnackBar.showError(context, state.message);
        } else if (state is VideoUploadSuccess) {
          setState(() {
            _introVideoId = state.fileId;
          });
          AppSnackBar.showSuccess(context, 'Video uploaded successfully');
        } else if (state is VideoUploadError) {
          AppSnackBar.showError(context, state.message);
        }
      },
      child: ProfileSettingsHub(
        pct: _profileCompletionPercentage(),
        personalPct: _personalCompletionPercentage(),
        businessPct: _businessCompletionPercentage(),
        interestsPct: _interestsCompletionPercentage(),
        privacyPct: _privacyCompletionPercentage(),
        contactVisibilityPct: _contactVisibilityPercentage(),
        onOpenPersonalDetails: () => _openPersonalDetails(context),
        onOpenWorkDetails: () => _openWorkDetails(context),
        onOpenManageInterests: () => _openManageInterests(context),
        onOpenManagePrivacy: () => _openManagePrivacy(context),
        onOpenContactVisibility: () => _openContactVisibility(context),
        onLaunchExternalUrl: _launchExternalUrl,
        onLogout: () => DialogUtils.showLogoutDialog(context),
      ),
    );
  }
}

class _LocalVideoPreviewPlayer extends StatefulWidget {
  final File videoFile;

  const _LocalVideoPreviewPlayer({required this.videoFile});

  @override
  State<_LocalVideoPreviewPlayer> createState() =>
      _LocalVideoPreviewPlayerState();
}

class _LocalVideoPreviewPlayerState extends State<_LocalVideoPreviewPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  Future<void> _initController() async {
    try {
      _controller = VideoPlayerController.file(widget.videoFile);
      await _controller.initialize();
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
        });
        await _controller.setLooping(true);
        await _controller.setVolume(1.0);
        await _controller.play();
      }
    } catch (e) {
      debugPrint('Error initializing local video: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return AspectRatio(
        aspectRatio: 9 / 16,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.white70, size: 40),
              const SizedBox(height: 8),
              const Text(
                'Could not load preview',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _initController,
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }
    if (!_isInitialized) {
      return const AspectRatio(
        aspectRatio: 9 / 16,
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    return AspectRatio(
      aspectRatio: _controller.value.aspectRatio > 0
          ? _controller.value.aspectRatio
          : 9 / 16,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _controller.value.isPlaying
                ? _controller.pause()
                : _controller.play();
          });
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller),
            if (!_controller.value.isPlaying)
              Container(
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 36,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
