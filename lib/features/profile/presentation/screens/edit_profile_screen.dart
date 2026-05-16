import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_business_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_images_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_basic_info_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_experience_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_skills_interests_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_social_links_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_professional_goals_section.dart';
import 'package:unity/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/upload_profile_file_usecase.dart';
import 'package:unity/features/profile/domain/usecases/download_image_usecase.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:sizer/sizer.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/utils/dialog_utils.dart';

/// Pale lavender (top) → warm cream (bottom), aligned with Profile Settings reference UI.
BoxDecoration get _profileSettingsGradientDecoration => const BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEDE8F5), Color(0xFFF7F2FB), Color(0xFFFFF8F1)],
    stops: [0.0, 0.42, 1.0],
  ),
);

class EditProfileScreen extends StatelessWidget {
  final UserProfile profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final dataSource = ProfileRemoteDataSourceImpl();
    final repository = ProfileRepositoryImpl(remoteDataSource: dataSource);

    return BlocProvider(
      create: (context) => EditProfileBloc(
        updateProfileUseCase: UpdateProfileUseCase(repository),
        uploadProfileFileUseCase: UploadProfileFileUseCase(repository),
        downloadImageUseCase: DownloadImageUseCase(repository),
      ),
      child: _EditProfileForm(profile: profile),
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  final UserProfile profile;
  const _EditProfileForm({required this.profile});

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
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
  late TextEditingController _linkedinController;
  late TextEditingController _facebookController;
  late TextEditingController _instagramController;
  late TextEditingController _websiteController;

  // New Business Controllers
  late TextEditingController _businessTypeController;
  late TextEditingController _businessSubCategoryController;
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

  String? _selectedGender;
  String? _preferredLanguage;
  String? _contactVisibility;
  DateTime? _selectedDate;

  // Toggles
  bool _willingToMentor = false;
  bool _openToCrossCityCollaboration = false;
  bool _openToSpeakingAtEvents = false;

  // Image State
  File? _selectedProfileImage;
  File? _selectedCoverImage;
  String? _selectedDefaultCoverUrl;
  String? _profilePhotoId;
  String? _coverPhotoId;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initControllers();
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
    _preferredLanguage = p.preferredLanguage;
    _contactVisibility = p.contactVisibility;
    _selectedDate = p.dob;

    _willingToMentor = p.willingToMentor;
    _openToCrossCityCollaboration = p.openToCrossCityCollaboration;
    _openToSpeakingAtEvents = p.openToSpeakingAtEvents;

    _profilePhotoId = p.profilePhotoId;
    _coverPhotoId = p.coverPhotoId;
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
    _linkedinController.dispose();
    _facebookController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    _businessTypeController.dispose();
    _businessSubCategoryController.dispose();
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

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    context.read<EditProfileBloc>().add(
      SubmitProfileEvent(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        companyName: _companyNameController.text.trim(),
        designation: _designationController.text.trim(),
        about: _aboutController.text.trim(),
        gender: _selectedGender ?? '',
        dob: _selectedDate ?? DateTime.now(),
        experienceYears: int.tryParse(_experienceYearsController.text) ?? 0,
        experienceSummary: _experienceSummaryController.text.trim(),
        city: _cityController.text.trim(),
        skills: _skills,
        interests: _interests,
        linkedin: _linkedinController.text.trim(),
        facebook: _facebookController.text.trim(),
        instagram: _instagramController.text.trim(),
        website: _websiteController.text.trim(),
        profilePhotoId: _profilePhotoId,
        coverPhotoId: _coverPhotoId,

        // New fields
        businessType: _businessTypeController.text.trim(),
        state: _stateController.text.trim(),
        country: _countryController.text.trim(),
        preferredLanguage: _preferredLanguage,
        businessSubCategory: _businessSubCategoryController.text.trim(),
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
        contactVisibility: _contactVisibility ?? 'connections',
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EditProfileBloc, EditProfileState>(
      listener: (context, state) {
        if (state is EditProfileSuccess) {
          AppSnackBar.showSuccess(context, state.message);
          final nav = Navigator.of(context);
          if (nav.canPop()) nav.pop(true);
          if (nav.canPop()) nav.pop(true);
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
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: _profileSettingsGradientDecoration,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildProfileSettingsHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 4.h),
                    child: _buildProfileSettingsHub(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSettingsHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(1.w, 0.5.h, 3.w, 1.5.h),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColor.textHeading,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          ),
          Expanded(
            child: Text(
              'Profile Settings',
              style: AppTypography.headingLarge.copyWith(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSettingsHub(BuildContext context) {
    final pct = _profileCompletionPercentage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ProfileStrengthCard(completionPercentage: pct),
        SizedBox(height: 2.h),
        _profileSectionTitle('My Profile'),
        SizedBox(height: 1.h),
        _profileSettingsCard(
          children: [
            _ProfileSettingsTile(
              icon: Iconsax.user_edit,
              label: 'My Identity',
              showImportantBadge: false,
              onTap: () => _openPersonalDetails(context),
            ),
            _ProfileSettingsTile(
              icon: Iconsax.briefcase,
              label: ' My Business',
              showImportantBadge: false,
              onTap: () => _openWorkDetails(context),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        _profileSettingsCard(
          children: [
            _ProfileSettingsTile(
              icon: Iconsax.diamonds,
              label: 'My Preferences',
              showImportantBadge: false,
              onTap: () => _openManageInterests(context),
            ),
            _ProfileSettingsTile(
              icon: Iconsax.eye_slash,
              label: ' Privacy & Visibility',
              showImportantBadge: false,
              onTap: () => _openManagePrivacy(context),
            ),
          ],
        ),
        SizedBox(height: 2.5.h),
        _profileSectionTitle('Account Settings'),
        SizedBox(height: 1.h),
        _profileSettingsCard(
          children: [
            _ProfileSettingsTile(
              icon: Iconsax.document_text,
              label: 'T&C',
              showImportantBadge: false,
              onTap: () => _launchExternalUrl(
                'https://peersglobal.com/terms-conditions/',
              ),
            ),
            _ProfileSettingsTile(
              icon: Iconsax.shield_tick,
              label: 'Privacy Policy',
              showImportantBadge: false,
              onTap: () =>
                  _launchExternalUrl('https://peersglobal.com/privacy-policy/'),
            ),
          ],
        ),
        SizedBox(height: 2.h),
        _profileSettingsCard(
          children: [
            _ProfileSettingsTile(
              icon: Iconsax.logout,
              label: 'Logout',
              showImportantBadge: false,
              onTap: () => DialogUtils.showLogoutDialog(context),
            ),
          ],
        ),
      ],
    );
  }

  /// Same rules as [UserProfile.completionPercentage], using current form values
  /// so the bar matches saved profile when unchanged and updates as you edit.
  int _profileCompletionPercentage() {
    int completed = 0;
    const total = 10;
    if (_firstNameController.text.trim().isNotEmpty) completed++;
    if (_lastNameController.text.trim().isNotEmpty) completed++;
    if (_companyNameController.text.trim().isNotEmpty) completed++;
    if (_designationController.text.trim().isNotEmpty) completed++;
    if (_aboutController.text.trim().isNotEmpty) completed++;
    if (_selectedGender != null) completed++;
    if (_selectedDate != null) completed++;
    final years = int.tryParse(_experienceYearsController.text.trim());
    if (years != null) completed++;
    if (_experienceSummaryController.text.trim().isNotEmpty) completed++;
    if (_skills.isNotEmpty || _interests.isNotEmpty) completed++;
    return ((completed / total) * 100).round().clamp(0, 100);
  }

  Widget _profileSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.headingMedium.copyWith(
        color: AppColor.black,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _profileSettingsCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: AppColor.divider.withValues(alpha: 0.85),
              ),
          ],
        ],
      ),
    );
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
          child: _EditProfileSectionScaffold(
            title: 'Personal Details',
            bottomBar: _buildBottomBar(),
            child: BlocBuilder<EditProfileBloc, EditProfileState>(
              builder: (context, state) {
                final isUploadingProfile =
                    state is ImageUploading && state.isProfilePhoto;
                final isUploadingCover =
                    state is ImageUploading && !state.isProfilePhoto;
                return Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 12.h),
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
                        SizedBox(height: 4.h),
                        EditProfileBasicInfoSection(
                          firstNameController: _firstNameController,
                          lastNameController: _lastNameController,
                          companyNameController: _companyNameController,
                          designationController: _designationController,
                          aboutController: _aboutController,
                          cityController: _cityController,
                          stateController: _stateController,
                          countryController: _countryController,
                          selectedGender: _selectedGender,
                          onGenderChanged: (v) =>
                              setState(() => _selectedGender = v),
                        ),
                        SizedBox(height: 4.h),
                        EditProfileExperienceSection(
                          yearsController: _experienceYearsController,
                          summaryController: _experienceSummaryController,
                          selectedDate: _selectedDate,
                          onSelectDate: () => _selectDate(context),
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

  Future<void> _openWorkDetails(BuildContext context) async {
    final bloc = context.read<EditProfileBloc>();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => BlocProvider.value(
          value: bloc,
          child: _EditProfileSectionScaffold(
            title: 'Work Details',
            bottomBar: _buildBottomBar(),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 12.h),
                child: Column(
                  children: [
                    EditProfileBusinessSection(
                      businessTypeController: _businessTypeController,
                      businessSubCategoryController:
                          _businessSubCategoryController,
                      companyTypeController: _companyTypeController,
                      yearOfEstablishmentController:
                          _yearOfEstablishmentController,
                      annualRevenueRangeController:
                          _annualRevenueRangeController,
                      numberOfEmployeesController: _numberOfEmployeesController,
                      gstNumberController: _gstNumberController,
                      businessWebsiteController: _businessWebsiteController,
                      businessAddressController: _businessAddressController,
                      businessPincodeController: _businessPincodeController,
                      secondaryMobileController: _secondaryMobileController,
                    ),
                    SizedBox(height: 4.h),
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
                      onAddHelp: (s) => setState(() => _iCanHelpWith.add(s)),
                      onRemoveHelp: (i) =>
                          setState(() => _iCanHelpWith.removeAt(i)),
                      onAddLookingFor: (s) =>
                          setState(() => _iAmLookingFor.add(s)),
                      onRemoveLookingFor: (i) =>
                          setState(() => _iAmLookingFor.removeAt(i)),
                      onAddKeyword: (s) =>
                          setState(() => _businessKeywords.add(s)),
                      onRemoveKeyword: (i) =>
                          setState(() => _businessKeywords.removeAt(i)),
                      onAddIndustry: (s) =>
                          setState(() => _industriesOfInterest.add(s)),
                      onRemoveIndustry: (i) =>
                          setState(() => _industriesOfInterest.removeAt(i)),
                      onAddGoal: (s) =>
                          setState(() => _collaborationGoals.add(s)),
                      onRemoveGoal: (i) =>
                          setState(() => _collaborationGoals.removeAt(i)),
                      onWillingToMentorChanged: (v) =>
                          setState(() => _willingToMentor = v),
                      onOpenToCrossCityChanged: (v) =>
                          setState(() => _openToCrossCityCollaboration = v),
                      onOpenToSpeakingChanged: (v) =>
                          setState(() => _openToSpeakingAtEvents = v),
                    ),
                  ],
                ),
              ),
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
          child: _EditProfileSectionScaffold(
            title: 'Manage Interests',
            bottomBar: _buildBottomBar(),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 12.h),
                child: EditProfileSkillsInterestsSection(
                  skills: _skills,
                  interests: _interests,
                  onAddSkill: (s) => setState(() => _skills.add(s)),
                  onRemoveSkill: (i) => setState(() => _skills.removeAt(i)),
                  onAddInterest: (s) => setState(() => _interests.add(s)),
                  onRemoveInterest: (i) =>
                      setState(() => _interests.removeAt(i)),
                ),
              ),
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
          child: _EditProfileSectionScaffold(
            title: 'Manage Privacy',
            bottomBar: _buildBottomBar(),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(4.w, 1.h, 4.w, 12.h),
                child: EditProfileSocialLinksSection(
                  linkedinController: _linkedinController,
                  facebookController: _facebookController,
                  instagramController: _instagramController,
                  twitterController: _twitterHandleController,
                  youtubeController: _youtubeChannelController,
                  websiteController: _websiteController,
                  contactVisibility: _contactVisibility,
                  onVisibilityChanged: (v) =>
                      setState(() => _contactVisibility = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget _buildBottomBar() {
    return BlocBuilder<EditProfileBloc, EditProfileState>(
      builder: (context, state) {
        final isLoading = state is EditProfileSubmitting;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 2.h),
            child: ElevatedButton(
              onPressed: isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColor.buttonbackgroundcolor,
                minimumSize: Size(double.infinity, 6.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(1.5.h),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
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
        height: 30.h,
        padding: EdgeInsets.all(2.h),
        child: Column(
          children: [
            Text('Select Default Cover', style: AppTypography.titleSmall.bold),
            SizedBox(height: 2.h),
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
                    width: 40.w,
                    margin: EdgeInsets.only(right: 3.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(1.h),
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
          colorScheme: const ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }
}

/// Profile strength summary — matches hub card styling; bar uses brand primary tones.
class _ProfileStrengthCard extends StatelessWidget {
  final int completionPercentage;

  const _ProfileStrengthCard({required this.completionPercentage});

  @override
  Widget build(BuildContext context) {
    final pct = completionPercentage.clamp(0, 100);
    final t = pct / 100.0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(4.w, 1.8.h, 4.w, 1.6.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profile strength',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$pct%',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          SizedBox(height: 1.2.h),
          LayoutBuilder(
            builder: (context, c) {
              final h = 10.0;
              final w = (c.maxWidth * t).clamp(0.0, c.maxWidth);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: c.maxWidth,
                    height: h,
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  if (w > 0)
                    Container(
                      width: w,
                      height: h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: const LinearGradient(
                          colors: [
                            AppColor.primaryDark,
                            AppColor.primary,
                            AppColor.primaryLight,
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          SizedBox(height: 1.h),
          Text(
            'Complete your profile to help peers find and collaborate with you',
            style: AppTypography.caption.copyWith(
              color: AppColor.textSecondary,
              height: 1.35,
            ),
          ),
          SizedBox(height: 1.4.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.2.h),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.smartphone_rounded, color: AppColor.primary, size: 20),
                SizedBox(width: 2.5.w),
                Expanded(
                  child: Text(
                    'Complete 100% to earn 1,000 Peers Global Coins',
                    style: AppTypography.caption.copyWith(
                      color: AppColor.primaryDark,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Inner screens opened from the Profile Settings hub — matches gradient shell & layout.
class _EditProfileSectionScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget bottomBar;

  const _EditProfileSectionScaffold({
    required this.title,
    required this.child,
    required this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: _profileSettingsGradientDecoration,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(1.w, 0.5.h, 3.w, 1.h),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: AppColor.textHeading,
                        size: 20,
                      ),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColor.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: child),
              bottomBar,
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showImportantBadge;

  const _ProfileSettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showImportantBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 3.5.w, vertical: 1.6.h),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColor.primaryUltraLight,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: AppColor.primary, size: 22),
                ),
              ),
              SizedBox(width: 3.5.w),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColor.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (showImportantBadge) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Important',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                SizedBox(width: 2.w),
              ],
              Icon(
                Iconsax.arrow_right_3,
                size: 18,
                color: AppColor.iconSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
