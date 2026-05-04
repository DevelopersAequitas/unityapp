import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/edit_profile_bloc.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_images_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_basic_info_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_experience_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_skills_interests_section.dart';
import 'package:unity/features/profile/presentation/widgets/edit_profile/edit_profile_social_links_section.dart';
import 'package:unity/features/profile/domain/usecases/update_profile_usecase.dart';
import 'package:unity/features/profile/domain/usecases/upload_profile_file_usecase.dart';
import 'package:unity/features/profile/domain/usecases/download_image_usecase.dart';
import 'package:unity/features/profile/data/repositories_impl/profile_repository_impl.dart';
import 'package:unity/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:sizer/sizer.dart';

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
  late TextEditingController _linkedinController;
  late TextEditingController _facebookController;
  late TextEditingController _instagramController;
  late TextEditingController _websiteController;

  // Lists and Selections
  late List<String> _skills;
  late List<String> _interests;
  String? _selectedGender;
  DateTime? _selectedDate;
  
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
    _experienceYearsController = TextEditingController(text: p.experienceYears?.toString() ?? '');
    _experienceSummaryController = TextEditingController(text: p.experienceSummary);
    _cityController = TextEditingController(text: p.location);
    _linkedinController = TextEditingController(text: p.socialLinks?.linkedin);
    _facebookController = TextEditingController(text: p.socialLinks?.facebook);
    _instagramController = TextEditingController(text: p.socialLinks?.instagram);
    _websiteController = TextEditingController(text: p.socialLinks?.website);

    _skills = List.from(p.skills);
    _interests = List.from(p.interests);
    _selectedGender = p.gender;
    _selectedDate = p.dob;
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
    _linkedinController.dispose();
    _facebookController.dispose();
    _instagramController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source, {required bool isProfile}) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: pickedFile.path,
      aspectRatio: isProfile ? const CropAspectRatio(ratioX: 1, ratioY: 1) : const CropAspectRatio(ratioX: 16, ratioY: 4),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Image',
          toolbarColor: AppColor.buttonbackgroundcolor,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: isProfile ? CropAspectRatioPreset.square : CropAspectRatioPreset.ratio16x9,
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
        context.read<EditProfileBloc>().add(UploadImageEvent(file: file, isProfilePhoto: isProfile));
      }
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    
    context.read<EditProfileBloc>().add(SubmitProfileEvent(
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
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EditProfileBloc, EditProfileState>(
      listener: (context, state) {
        if (state is EditProfileSuccess) {
          AppSnackBar.showSuccess(context, state.message);
          Navigator.pop(context, true);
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
        backgroundColor: Colors.white,
        appBar: const SharedAppBar(titleText: 'Edit Profile'),
        bottomNavigationBar: _buildBottomBar(),
        body: BlocBuilder<EditProfileBloc, EditProfileState>(
          builder: (context, state) {
            final isUploadingProfile = state is ImageUploading && state.isProfilePhoto;
            final isUploadingCover = state is ImageUploading && !state.isProfilePhoto;
            
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(4.w, 2.h, 4.w, 15.h),
              child: Form(
                key: _formKey,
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
                      onPickProfileImage: () => _showSourceDialog(isProfile: true),
                      onPickCoverImage: () => _showSourceDialog(isProfile: false),
                    ),
                    SizedBox(height: 4.h),
                    EditProfileBasicInfoSection(
                      firstNameController: _firstNameController,
                      lastNameController: _lastNameController,
                      companyNameController: _companyNameController,
                      designationController: _designationController,
                      aboutController: _aboutController,
                      cityController: _cityController,
                      selectedGender: _selectedGender,
                      onGenderChanged: (v) => setState(() => _selectedGender = v),
                    ),
                    SizedBox(height: 4.h),
                    EditProfileExperienceSection(
                      yearsController: _experienceYearsController,
                      summaryController: _experienceSummaryController,
                      selectedDate: _selectedDate,
                      onSelectDate: () => _selectDate(context),
                    ),
                    SizedBox(height: 4.h),
                    EditProfileSkillsInterestsSection(
                      skills: _skills,
                      interests: _interests,
                      onAddSkill: (s) => setState(() => _skills.add(s)),
                      onRemoveSkill: (i) => setState(() => _skills.removeAt(i)),
                      onAddInterest: (s) => setState(() => _interests.add(s)),
                      onRemoveInterest: (i) => setState(() => _interests.removeAt(i)),
                    ),
                    SizedBox(height: 4.h),
                    EditProfileSocialLinksSection(
                      linkedinController: _linkedinController,
                      facebookController: _facebookController,
                      instagramController: _instagramController,
                      websiteController: _websiteController,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(1.5.h)),
              ),
              child: isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : Text('Save Changes', style: AppTypography.titleSmall.semiBold.withColor(Colors.white)),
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
            ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Camera'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera, isProfile: isProfile); }),
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Gallery'), onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery, isProfile: isProfile); }),
            if (!isProfile) ListTile(leading: const Icon(Icons.image), title: const Text('Default Covers'), onTap: () { Navigator.pop(context); _showDefaultCoverSelection(); }),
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
                    context.read<EditProfileBloc>().add(DownloadAndUploadImageEvent(url: defaultCovers[index], isProfilePhoto: false));
                  },
                  child: Container(
                    width: 40.w,
                    margin: EdgeInsets.only(right: 3.w),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(1.h), image: DecorationImage(image: NetworkImage(defaultCovers[index]), fit: BoxFit.cover)),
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
      builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppColor.buttonbackgroundcolor)), child: child!),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }
}
