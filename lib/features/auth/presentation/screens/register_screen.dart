import '../../../../core/utils/first_registration_paywall_manager.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/datasources/location_remote_datasource.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/services/deferred_referral_service.dart';
import '../../../../core/services/profile_photo_verification_service.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/utils/app_image_picker_helper.dart';
import '../../../../core/widgets/location_picker_sheet.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../events/domain/entities/event_entity.dart';
import '../../domain/entities/register_params.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/register_bloc.dart';
import '../bloc/register_event.dart';
import '../bloc/register_state.dart';
import '../widgets/register_progress_header.dart';
import '../widgets/register_referral_section.dart';
import '../widgets/register_step1_view.dart';
import '../widgets/register_step_switcher.dart';
import '../widgets/signup_phone_otp_sheet.dart';
import '../../../home/presentation/widgets/complete_business_profile_prompt.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/ai_category_suggestion_model.dart';
import '../../data/models/linkedin_profile_model.dart';
import 'register_form_controllers.dart';

class RegisterScreen extends StatefulWidget {
  final String? initialReferralCode;
  final LinkedInProfileModel? linkedInProfile;

  const RegisterScreen({
    super.key,
    this.initialReferralCode,
    this.linkedInProfile,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = RegisterFormControllers();
  late final PageController _pageController;
  final _locationDataSource = LocationRemoteDataSourceImpl(
    dioClient: DioClient(),
  );

  int? _mainCategoryId;
  String? _mainCategoryName;
  int? _categoryId;
  String? _categoryName;
  bool _isOtherCategory = false;
  String? _selectedCityId;
  String? _selectedCity;
  String? _selectedDob;
  String? _profilePhotoId;
  double? _latitude;
  double? _longitude;
  bool _isDraftLoaded = false;
  AiCategorySuggestionModel? _aiSuggestion;
  bool _isAiSuggesting = false;
  bool _isAiApplied = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: widget.linkedInProfile != null ? 1 : 0,
    );
    _setupDraftAutoSave();

    // Prefill profile if registering through LinkedIn
    if (widget.linkedInProfile != null) {
      final p = widget.linkedInProfile!;
      if (p.firstName.isNotEmpty) _form.firstName.text = p.firstName;
      if (p.lastName.isNotEmpty) _form.lastName.text = p.lastName;
      if (p.email.isNotEmpty) _form.email.text = p.email;
      if (p.avatar != null && p.avatar!.isNotEmpty) {
        _profilePhotoId = p.avatar;
      }
      if (p.phone != null && p.phone!.isNotEmpty) {
        _form.phone.text = p.phone!;
      }
      if (p.dob != null && p.dob!.isNotEmpty) {
        _selectedDob = p.dob;
      }
      if (p.city != null && p.city!.isNotEmpty) {
        _selectedCity = p.city;
      }
      if (p.companyName != null && p.companyName!.isNotEmpty) {
        _form.companyName.text = p.companyName!;
      }
      if (p.designation != null && p.designation!.isNotEmpty) {
        _form.designation.text = p.designation!;
      }
    }

    final queuedRef = DeepLinkService.instance.queuedReferralCode;
    final initialRef =
        (widget.initialReferralCode != null &&
            widget.initialReferralCode!.trim().isNotEmpty)
        ? widget.initialReferralCode!.trim()
        : queuedRef;

    if (initialRef != null && initialRef.trim().isNotEmpty) {
      _form.referral.text = initialRef.trim().toUpperCase();
    } else {
      _loadCachedReferralCode();
    }

    final bloc = context.read<RegisterBloc>();
    bloc.add(const RegisterDraftLoadRequested());
    bloc.add(const RegisterMainCategoriesRequested());

    if (initialRef != null && initialRef.trim().isNotEmpty) {
      bloc.add(
        RegisterReferralCodeValidationRequested(
          initialRef.trim().toUpperCase(),
        ),
      );
    }

    // If arriving with a LinkedIn profile, navigate directly to Step 2 for category things
    // and run Gemini AI Category suggestion
    if (widget.linkedInProfile != null) {
      final p = widget.linkedInProfile!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        bloc.add(const RegisterStepChanged(2));
        _suggestCategoryWithGemini(linkedIn: p, showSnackbar: false);
      });
    }
  }

  Future<void> _loadCachedReferralCode() async {
    try {
      final code =
          await HiveCacheStore().get<String>(
            AppCacheBoxes.authBox,
            'pending_event_referral_code',
          ) ??
          await HiveCacheStore().get<String>(
            AppCacheBoxes.authBox,
            'pending_referral_code',
          );
      if (code != null && code.trim().isNotEmpty && mounted) {
        final cleanCode = code.trim().toUpperCase();
        if (_form.referral.text.trim().isEmpty) {
          _form.referral.text = cleanCode;
          context.read<RegisterBloc>().add(
            RegisterReferralCodeValidationRequested(cleanCode),
          );
        }
        return;
      }

      // Fallback (especially on iOS): check if a referral link/code was copied to clipboard
      if (mounted && _form.referral.text.trim().isEmpty) {
        final clipCode = await DeferredReferralService.instance
            .checkClipboardReferral();
        if (clipCode != null && clipCode.trim().isNotEmpty && mounted) {
          final cleanClipCode = clipCode.trim().toUpperCase();
          if (_form.referral.text.trim().isEmpty) {
            _form.referral.text = cleanClipCode;
            context.read<RegisterBloc>().add(
              RegisterReferralCodeValidationRequested(cleanClipCode),
            );
          }
        }
      }
    } catch (_) {}
  }

  void _setupDraftAutoSave() {
    _form.firstName.addListener(_autoSaveDraft);
    _form.lastName.addListener(_autoSaveDraft);
    _form.email.addListener(_autoSaveDraft);
    _form.phone.addListener(_autoSaveDraft);
    _form.companyName.addListener(_autoSaveDraft);
    _form.designation.addListener(_autoSaveDraft);
    _form.companyAddress.addListener(_autoSaveDraft);
    _form.otherCategory.addListener(_autoSaveDraft);
    _form.referral.addListener(_autoSaveDraft);
  }

  void _removeDraftAutoSave() {
    _form.firstName.removeListener(_autoSaveDraft);
    _form.lastName.removeListener(_autoSaveDraft);
    _form.email.removeListener(_autoSaveDraft);
    _form.phone.removeListener(_autoSaveDraft);
    _form.companyName.removeListener(_autoSaveDraft);
    _form.designation.removeListener(_autoSaveDraft);
    _form.companyAddress.removeListener(_autoSaveDraft);
    _form.otherCategory.removeListener(_autoSaveDraft);
    _form.referral.removeListener(_autoSaveDraft);
  }

  void _autoSaveDraft() {
    if (!_isDraftLoaded) return;
    final isOther =
        _isOtherCategory ||
        (_categoryName != null &&
            (_categoryName!.trim().toLowerCase() == 'other' ||
                _categoryName!.trim().toLowerCase() == 'others'));
    final otherName = isOther ? _form.otherCategory.text.trim() : null;

    context.read<RegisterBloc>().add(
      RegisterDraftSaveRequested(
        RegisterParams(
          firstName: _form.firstName.text,
          lastName: _form.lastName.text,
          email: _form.email.text,
          phone: _form.phone.text,
          countryCode: _form.countryCode,
          dob: _selectedDob ?? '',
          cityId: _selectedCityId,
          city: _selectedCity ?? '',
          profilePhotoId: _profilePhotoId,
          companyName: _form.companyName.text,
          designation: _form.designation.text.trim(),
          mainBusinessCategoryId: _mainCategoryId,
          mainBusinessCategoryName: _mainCategoryName,
          businessCategoryId: isOther ? null : _categoryId,
          businessCategoryName: isOther ? 'Other' : _categoryName,
          level1CategoryId: _mainCategoryId,
          level4CategoryId: isOther ? null : _categoryId,
          isOtherCategory: isOther,
          otherCategoryName: otherName,
          companyAddress: _form.companyAddress.text,
          latitude: _latitude,
          longitude: _longitude,
          referralCode: _form.referral.text.isNotEmpty
              ? _form.referral.text
              : null,
          linkedInCode: widget.linkedInProfile?.code,
          linkedInToken: widget.linkedInProfile?.token,
          linkedInRedirectUri: widget.linkedInProfile?.redirectUri,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _removeDraftAutoSave();
    _pageController.dispose();
    _form.dispose();
    super.dispose();
  }

  void _onBack(BuildContext context, int currentStep) {
    if (currentStep > 1) {
      context.read<RegisterBloc>().add(const RegisterPreviousStepRequested());
    } else {
      Navigator.of(context).pop();
    }
  }

  /// Phone number (digits only, with country code) that was verified via
  /// WhatsApp OTP in this session, and the token proving it.
  String? _verifiedPhoneKey;
  String? _phoneVerificationToken;

  String get _currentPhoneKey =>
      '${_form.countryCode}${_form.phone.text.replaceAll(RegExp(r'\D'), '')}';

  void _submitStep1(BuildContext context) {
    FocusScope.of(context).unfocus();
    final isLinkedIn = widget.linkedInProfile != null;
    final alreadyVerified =
        !isLinkedIn &&
        _verifiedPhoneKey == _currentPhoneKey &&
        (_phoneVerificationToken?.isNotEmpty ?? false);
    context.read<RegisterBloc>().add(
      RegisterStep1Submitted(
        firstName: _form.firstName.text,
        lastName: _form.lastName.text,
        email: _form.email.text,
        phone: _form.phone.text,
        countryCode: _form.countryCode,
        dob: _selectedDob ?? '',
        cityId: _selectedCityId,
        city: _selectedCity ?? '',
        profilePhotoId: _profilePhotoId,
        linkedInCode: widget.linkedInProfile?.code,
        linkedInToken: widget.linkedInProfile?.token,
        linkedInRedirectUri: widget.linkedInProfile?.redirectUri,
        // Normal signup is a single step: create the account right away.
        // LinkedIn signup keeps its existing 2-step flow.
        registerImmediately: widget.linkedInProfile == null,
        phoneVerificationToken: alreadyVerified
            ? _phoneVerificationToken
            : null,
        referralCode: _form.referral.text.trim().isNotEmpty
            ? _form.referral.text.trim()
            : null,
      ),
    );
  }

  void _submitStep2(BuildContext context) {
    FocusScope.of(context).unfocus();

    final cleanPhone = _form.phone.text.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.isEmpty || cleanPhone.length < 5) {
      AppSnackBar.showInfo(
        context,
        'Please enter your mobile phone number on Step 1 to complete registration.',
      );
      context.read<RegisterBloc>().add(const RegisterStepChanged(1));
      return;
    }

    final isOther =
        _isOtherCategory ||
        (_categoryName != null &&
            (_categoryName!.trim().toLowerCase() == 'other' ||
                _categoryName!.trim().toLowerCase() == 'others'));
    final otherName = isOther ? _form.otherCategory.text.trim() : null;

    final updatedDraft = RegisterParams(
      firstName: _form.firstName.text.trim(),
      lastName: _form.lastName.text.trim(),
      email: _form.email.text.trim(),
      phone: cleanPhone,
      countryCode: _form.countryCode,
      dob: _selectedDob ?? '',
      cityId: _selectedCityId,
      city: _selectedCity ?? '',
      profilePhotoId: _profilePhotoId,
      companyName: _form.companyName.text.trim(),
      designation: _form.designation.text.trim(),
      companyAddress: _form.companyAddress.text.trim(),
      mainBusinessCategoryId: _mainCategoryId,
      mainBusinessCategoryName: _mainCategoryName,
      businessCategoryId: isOther ? null : _categoryId,
      businessCategoryName: isOther ? 'Other' : _categoryName,
      level1CategoryId: _mainCategoryId,
      level4CategoryId: isOther ? null : _categoryId,
      isOtherCategory: isOther,
      otherCategoryName: otherName,
      latitude: _latitude,
      longitude: _longitude,
      referralCode: _form.referral.text.trim().isNotEmpty
          ? _form.referral.text.trim()
          : null,
      linkedInCode: widget.linkedInProfile?.code,
      linkedInToken: widget.linkedInProfile?.token,
      linkedInRedirectUri: widget.linkedInProfile?.redirectUri,
    );
    context.read<RegisterBloc>().add(RegisterDraftSaveRequested(updatedDraft));

    context.read<RegisterBloc>().add(
      RegisterStep2Submitted(
        companyName: _form.companyName.text,
        designation: _form.designation.text.trim(),
        mainCategoryId: _mainCategoryId,
        mainCategoryName: _mainCategoryName,
        categoryId: isOther ? null : _categoryId,
        categoryName: isOther ? 'Other' : _categoryName,
        level1Id: _mainCategoryId,
        level4Id: isOther ? null : _categoryId,
        isOtherCategory: isOther,
        otherCategoryName: otherName,
        companyAddress: _form.companyAddress.text,
        latitude: _latitude,
        longitude: _longitude,
        referralCode: _form.referral.text,
        linkedInCode: widget.linkedInProfile?.code,
        linkedInToken: widget.linkedInProfile?.token,
        linkedInRedirectUri: widget.linkedInProfile?.redirectUri,
      ),
    );
  }

  Future<void> _pickLocation(BuildContext context) async {
    final result = await LocationPickerSheet.show(
      context,
      initialLatitude: _latitude,
      initialLongitude: _longitude,
    );

    if (result != null) {
      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
        if (result.address.trim().isNotEmpty) {
          _form.companyAddress.text = result.address.trim();
        }
      });
      _autoSaveDraft();
      if (context.mounted) {
        AppSnackBar.showSuccess(
          context,
          'Company location pinned successfully.',
        );
      }
    }
  }

  Future<void> _pickMainCategory(
    BuildContext context,
    RegisterState state,
  ) async {
    final picked = await RegisterFormControllers.pickCategory(
      context,
      title: 'Select your Industry / Interests',
      categories: state.mainCategories,
      selectedId: _mainCategoryId,
    );
    if (picked != null) {
      final newMainId = picked.id is int
          ? picked.id as int
          : int.tryParse(picked.id.toString());
      setState(() {
        _mainCategoryId = newMainId;
        _mainCategoryName = picked.name;
        _categoryId = null;
        _categoryName = null;
        _isOtherCategory = false;
        _form.otherCategory.clear();
      });
      _autoSaveDraft();
      if (context.mounted && newMainId != null) {
        context.read<RegisterBloc>().add(
          RegisterSubcategoriesRequested(newMainId),
        );
      }
    }
  }

  Future<void> _pickSubCategory(
    BuildContext context,
    RegisterState state,
  ) async {
    if (_mainCategoryId == null) {
      AppSnackBar.showInfo(
        context,
        'Please select Industry / Interests first.',
      );
      await _pickMainCategory(context, state);
      if (_mainCategoryId == null || !context.mounted) return;
    }

    final currentState = context.read<RegisterBloc>().state;
    final subList = currentState.subCategories.isNotEmpty
        ? currentState.subCategories
        : state.subCategories;

    final picked = await RegisterFormControllers.pickCategory(
      context,
      title: 'Select Business Category',
      categories: subList,
      selectedId: _isOtherCategory ? 'other' : _categoryId,
    );
    if (picked != null) {
      final isOther =
          picked.isOther ||
          picked.id == 'other' ||
          picked.name.trim().toLowerCase() == 'other' ||
          picked.name.trim().toLowerCase() == 'others';

      setState(() {
        _isOtherCategory = isOther;
        if (isOther) {
          _categoryId = null;
          _categoryName = 'Other';
        } else {
          _categoryId = picked.id is int
              ? picked.id as int
              : int.tryParse(picked.id.toString());
          _categoryName = picked.name;
          _form.otherCategory.clear();
        }
      });
      _autoSaveDraft();
    }
  }

  Future<void> _suggestCategoryWithGemini({
    LinkedInProfileModel? linkedIn,
    bool showSnackbar = true,
  }) async {
    final lp = linkedIn ?? widget.linkedInProfile;
    final company = _form.companyName.text.trim().isNotEmpty
        ? _form.companyName.text.trim()
        : (lp?.companyName?.trim() ?? '');
    final designation = _form.designation.text.trim().isNotEmpty
        ? _form.designation.text.trim()
        : (lp?.designation?.trim() ?? lp?.headline?.trim() ?? '');
    final address = _form.companyAddress.text.trim().isNotEmpty
        ? _form.companyAddress.text.trim()
        : (_selectedCity ?? lp?.city ?? '');

    final effectiveCompany = company.isNotEmpty
        ? company
        : (designation.isNotEmpty
              ? designation
              : (lp != null && lp.firstName.isNotEmpty
                    ? '${lp.firstName} ${lp.lastName} Services'
                    : ''));

    if (effectiveCompany.isEmpty && designation.isEmpty) {
      if (showSnackbar && mounted) {
        AppSnackBar.showInfo(
          context,
          'Please enter your Company Name or Designation first.',
        );
      }
      return;
    }

    setState(() {
      _isAiSuggesting = true;
      _isAiApplied = false;
    });

    try {
      final remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
      final suggestion = await remoteDataSource.suggestCategory(
        companyName: effectiveCompany,
        designation: designation.isNotEmpty ? designation : null,
        description:
            'LinkedIn Member: ${lp?.fullName ?? _form.firstName.text}. Location: $address',
      );

      if (mounted) {
        setState(() {
          _aiSuggestion = suggestion;
          _isAiSuggesting = false;
        });
        if (suggestion != null && suggestion.mainCategoryName.isNotEmpty) {
          _applyAiSuggestion(showSuccessToast: showSnackbar);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isAiSuggesting = false;
        });
        if (showSnackbar) {
          AppSnackBar.showError(
            context,
            'Could not generate AI category suggestion. Please select manually.',
          );
        }
      }
    }
  }

  void _applyAiSuggestion({bool showSuccessToast = true}) {
    if (_aiSuggestion == null) return;
    final state = context.read<RegisterBloc>().state;
    final suggestedMain = _aiSuggestion!.suggestedMainCategory;

    dynamic matchedMain;
    if (suggestedMain.id != null) {
      for (final c in state.mainCategories) {
        if (c.id.toString() == suggestedMain.id.toString()) {
          matchedMain = c;
          break;
        }
      }
    }
    if (matchedMain == null && suggestedMain.name.isNotEmpty) {
      for (final c in state.mainCategories) {
        if (c.name.toLowerCase().contains(suggestedMain.name.toLowerCase()) ||
            suggestedMain.name.toLowerCase().contains(c.name.toLowerCase())) {
          matchedMain = c;
          break;
        }
      }
    }

    setState(() {
      if (matchedMain != null) {
        _mainCategoryId = matchedMain.id is int
            ? matchedMain.id as int
            : int.tryParse(matchedMain.id.toString());
        _mainCategoryName = matchedMain.name;
      } else {
        _mainCategoryId = suggestedMain.id;
        _mainCategoryName = suggestedMain.name;
      }
      _isOtherCategory = false;
      _form.otherCategory.clear();
      _isAiApplied = true;
    });

    if (_mainCategoryId != null) {
      context.read<RegisterBloc>().add(
        RegisterSubcategoriesRequested(_mainCategoryId!),
      );
    }

    _autoSaveDraft();
    if (showSuccessToast && mounted) {
      AppSnackBar.showSuccess(
        context,
        'Applied category: ${_mainCategoryName ?? suggestedMain.name}',
      );
    }
  }

  bool _isLocalFilePath(String? p) {
    if (p == null || p.trim().isEmpty) return false;
    final path = p.trim();
    if (path.startsWith('http://') || path.startsWith('https://')) return false;
    return path.startsWith('/') ||
        path.startsWith('file:') ||
        path.contains(RegExp(r'^[A-Za-z]:[\\/]')) ||
        path.contains('/cache/') ||
        path.contains('/data/') ||
        path.contains(r'\cache\') ||
        path.contains(r'\data\') ||
        path.endsWith('.jpg') ||
        path.endsWith('.png') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.webp');
  }

  Future<File?> _persistDraftPhoto(String sourcePath) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final draftDir = Directory('${appDir.path}/registration_draft');
      if (!draftDir.existsSync()) {
        await draftDir.create(recursive: true);
      }
      final cleanPath = sourcePath.replaceFirst('file://', '');
      final ext = cleanPath.contains('.') ? cleanPath.split('.').last : 'jpg';
      final targetPath = '${draftDir.path}/draft_profile_photo.$ext';
      final sourceFile = File(cleanPath);
      if (await sourceFile.exists()) {
        final targetFile = File(targetPath);
        if (await targetFile.exists()) {
          try {
            await targetFile.delete();
          } catch (_) {}
        }
        return await sourceFile.copy(targetPath);
      }
    } catch (e) {
      debugPrint('Failed to persist draft photo: $e');
    }
    return null;
  }

  void _applyDraft(RegisterParams draft) {
    _form.populateFromDraft(draft);

    // Keep LinkedIn prefill if arriving through LinkedIn
    if (widget.linkedInProfile != null) {
      final p = widget.linkedInProfile!;
      if (p.firstName.isNotEmpty) _form.firstName.text = p.firstName;
      if (p.lastName.isNotEmpty) _form.lastName.text = p.lastName;
      if (p.email.isNotEmpty) _form.email.text = p.email;
      if (p.avatar != null && p.avatar!.isNotEmpty) {
        _profilePhotoId = p.avatar;
      }
    }

    bool hadDeadPhoto = false;
    setState(() {
      if (draft.dob.isNotEmpty) _selectedDob = draft.dob;
      if (draft.city.isNotEmpty) _selectedCity = draft.city;
      if (draft.cityId != null && draft.cityId!.isNotEmpty) {
        _selectedCityId = draft.cityId;
      }
      if (draft.profilePhotoId != null && draft.profilePhotoId!.isNotEmpty) {
        final path = draft.profilePhotoId!;
        final isLocal = _isLocalFilePath(path);
        if (isLocal && !File(path.replaceFirst('file://', '')).existsSync()) {
          _profilePhotoId = null;
          hadDeadPhoto = true;
        } else {
          _profilePhotoId = path;
        }
      }
      if (draft.mainBusinessCategoryId != null) {
        _mainCategoryId = draft.mainBusinessCategoryId;
        _mainCategoryName = draft.mainBusinessCategoryName;
      }
      if (draft.businessCategoryId != null) {
        _categoryId = draft.businessCategoryId;
        _categoryName = draft.businessCategoryName;
      }
      _isOtherCategory = draft.isOtherCategory;
      if (draft.otherCategoryName != null &&
          draft.otherCategoryName!.isNotEmpty) {
        _form.otherCategory.text = draft.otherCategoryName!;
      }
      _latitude = draft.latitude;
      _longitude = draft.longitude;
      _isDraftLoaded = true;
    });

    if (hadDeadPhoto) {
      _autoSaveDraft();
    }

    if (_mainCategoryId != null && mounted) {
      context.read<RegisterBloc>().add(
        RegisterSubcategoriesRequested(_mainCategoryId),
      );
    }
  }

  Future<void> _verifyPhoneThenRegister(BuildContext context) async {
    final digits = _form.phone.text.replaceAll(RegExp(r'\D'), '');
    final token = await SignupPhoneOtpSheet.show(
      context,
      countryCode: _form.countryCode,
      phoneDigits: digits,
    );
    if (!context.mounted) return;
    if (token == null || token.isEmpty) {
      // User cancelled / wants to change number: back to the form.
      context.read<RegisterBloc>().add(const RegisterStepChanged(1));
      return;
    }
    _verifiedPhoneKey = _currentPhoneKey;
    _phoneVerificationToken = token;
    _submitStep1(context);
  }

  void _onStateChanged(BuildContext context, RegisterState state) {
    if (!_isDraftLoaded &&
        (state.status == RegisterStatus.draftLoaded ||
            state.params != const RegisterParams())) {
      _applyDraft(state.params);
    } else if (!_isDraftLoaded && state.status == RegisterStatus.stepReady) {
      _isDraftLoaded = true;
    }

    if (state.mainCategories.isNotEmpty &&
        _aiSuggestion != null &&
        !_isAiApplied) {
      _applyAiSuggestion(showSuccessToast: false);
    }

    if (_pageController.hasClients &&
        _pageController.page?.round() != state.currentStep - 1) {
      _pageController.animateToPage(
        state.currentStep - 1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
    if (state.status == RegisterStatus.phoneVerificationRequired) {
      _verifyPhoneThenRegister(context);
      return;
    }
    if (state.status == RegisterStatus.success) {
      if (widget.linkedInProfile == null) {
        CompleteBusinessProfilePrompt.showAfterSignup = true;
      }
      AppSnackBar.showSuccess(
        context,
        state.successMessage ?? 'Registration successful.',
      );
      final pendingEventId = DeepLinkService.instance.queuedEventId;
      final pendingOccurrenceId =
          DeepLinkService.instance.queuedOccurrenceId ?? '';
      DeepLinkService.instance.clearQueue();

      FirstRegistrationPaywallManager.markNewRegistrationCompleted();
      context.read<AuthBloc>().add(const AuthCheckRequested());

      if (pendingEventId != null && pendingEventId.trim().isNotEmpty) {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
        Navigator.of(context).pushNamed(
          AppRoutes.eventDetail,
          arguments: EventEntity(
            eventId: pendingEventId.trim(),
            occurrenceId: pendingOccurrenceId.trim(),
            title: '',
            description: '',
            eventType: '',
            eventCategory: '',
            mode: '',
          ),
        );
      } else {
        Navigator.of(
          context,
        ).pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
      }
    } else if (state.status == RegisterStatus.error &&
        state.errorMessage != null) {
      AppSnackBar.showError(context, state.errorMessage!);
    }
  }

  Future<void> _selectCity(BuildContext context) async {
    final sel = await RegisterFormControllers.pickCity(
      context,
      dataSource: _locationDataSource,
      selectedCityId: _selectedCityId,
    );
    if (sel != null) {
      setState(() {
        _selectedCityId = sel.id;
        _selectedCity = sel.label;
      });
      _autoSaveDraft();
    }
  }

  Future<void> _selectDob(BuildContext context) async {
    final sel = await RegisterFormControllers.pickDateOfBirth(
      context,
      initialDate: AppDateFormatter.parseFlexible(_selectedDob),
    );
    if (sel != null) {
      setState(() => _selectedDob = sel);
      _autoSaveDraft();
    }
  }

  Future<void> _selectPhoto(BuildContext context) async {
    final file = await AppImagePickerHelper.pickProfilePhoto(context);
    if (file != null && context.mounted) {
      // Save the picked image into a persistent application directory
      // so it will never be wiped out by OS cache purges when the app is closed.
      final persistentFile =
          await _persistDraftPhoto(file.path) ?? File(file.path);

      if (!context.mounted) return;
      final photoService = ProfilePhotoVerificationService.forRegistration();
      AppSnackBar.showInfo(
        context,
        photoService.skipsVerification
            ? 'Uploading photo...'
            : 'Verifying photo quality...',
      );

      try {
        final verification = await photoService.verifyAndUploadProfilePhoto(
          persistentFile,
        );

        if (!context.mounted) return;

        if (!verification.isValid) {
          AppSnackBar.showWarning(
            context,
            verification.reason,
            duration: const Duration(seconds: 5),
          );
          return;
        }

        setState(
          () => _profilePhotoId = verification.fileId ?? persistentFile.path,
        );
        _autoSaveDraft();
        AppSnackBar.showSuccess(
          context,
          photoService.skipsVerification
              ? 'Profile photo selected.'
              : 'Profile photo verified & selected.',
        );
      } catch (_) {
        if (context.mounted) {
          setState(() => _profilePhotoId = persistentFile.path);
          _autoSaveDraft();
          AppSnackBar.showSuccess(context, 'Profile photo selected.');
        }
      }
    }
  }

  Widget _buildSingleStepForm(BuildContext context, RegisterState state) {
    return RegisterStep1View(
      firstNameController: _form.firstName,
      lastNameController: _form.lastName,
      emailController: _form.email,
      phoneController: _form.phone,
      countryCode: _form.countryCode,
      dob: _selectedDob,
      city: _selectedCity,
      profilePhotoPath: _profilePhotoId,
      isLinkedIn: false,
      isLoading: state.status == RegisterStatus.submitting,
      continueLabel: 'Create account',
      onCountryCodeChanged: (c) {
        setState(() => _form.countryCode = c);
        _autoSaveDraft();
      },
      onSelectDob: () => _selectDob(context),
      onSelectCity: () => _selectCity(context),
      onSelectPhoto: () => _selectPhoto(context),
      onContinue: () => _submitStep1(context),
      extraSection: RegisterReferralSection(
        controller: _form.referral,
        isValidating: state.isReferralValidating,
        validation: state.referralValidation,
        onValidate: () {
          final code = _form.referral.text.trim();
          if (code.isNotEmpty) {
            context.read<RegisterBloc>().add(
              RegisterReferralCodeValidationRequested(code),
            );
          }
        },
        onClear: () {
          _form.referral.clear();
          context.read<RegisterBloc>().add(const RegisterReferralCodeCleared());
          _autoSaveDraft();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RegisterBloc, RegisterState>(
      listener: _onStateChanged,
      builder: (context, state) {
        return PopScope(
          canPop: state.currentStep == 1,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && state.currentStep > 1) {
              _onBack(context, state.currentStep);
            }
          },
          child: Scaffold(
            body: AuthAmbientBackground(
              child: SafeArea(
                child: ResponsiveContainer(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 8,
                        ),
                        child: widget.linkedInProfile == null
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: IconButton(
                                  onPressed: () =>
                                      _onBack(context, state.currentStep),
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 20,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 40,
                                    minHeight: 40,
                                  ),
                                ),
                              )
                            : RegisterProgressHeader(
                                currentStep: state.currentStep,
                                onBack: () =>
                                    _onBack(context, state.currentStep),
                              ),
                      ),
                      Expanded(
                        child: widget.linkedInProfile == null
                            ? _buildSingleStepForm(context, state)
                            : RegisterStepSwitcher(
                                pageController: _pageController,
                                state: state,
                                isLoading:
                                    state.status == RegisterStatus.submitting,
                                firstNameController: _form.firstName,
                                lastNameController: _form.lastName,
                                emailController: _form.email,
                                phoneController: _form.phone,
                                countryCode: _form.countryCode,
                                onCountryCodeChanged: (c) {
                                  setState(() => _form.countryCode = c);
                                  _autoSaveDraft();
                                },
                                companyNameController: _form.companyName,
                                designationController: _form.designation,
                                companyAddressController: _form.companyAddress,
                                otherCategoryController: _form.otherCategory,
                                referralController: _form.referral,
                                mainCategoryName: _mainCategoryName,
                                categoryName: _categoryName,
                                isOtherCategory: _isOtherCategory,
                                city: _selectedCity,
                                dob: _selectedDob,
                                profilePhotoPath: _profilePhotoId,
                                isLinkedIn: widget.linkedInProfile != null,
                                latitude: _latitude,
                                longitude: _longitude,
                                aiSuggestion: _aiSuggestion,
                                isAiSuggesting: _isAiSuggesting,
                                onSuggestWithAi: _suggestCategoryWithGemini,
                                onApplyAiSuggestion: _applyAiSuggestion,
                                isAiApplied: _isAiApplied,
                                onSelectMainCategory: () =>
                                    _pickMainCategory(context, state),
                                onSelectCategory: () =>
                                    _pickSubCategory(context, state),
                                onSelectCity: () => _selectCity(context),
                                onSelectDob: () => _selectDob(context),
                                onSelectPhoto: () => _selectPhoto(context),
                                onPickLocation: () => _pickLocation(context),
                                onValidateReferral: () {
                                  final code = _form.referral.text.trim();
                                  if (code.isNotEmpty) {
                                    context.read<RegisterBloc>().add(
                                      RegisterReferralCodeValidationRequested(
                                        code,
                                      ),
                                    );
                                  }
                                },
                                onClearReferral: () {
                                  _form.referral.clear();
                                  context.read<RegisterBloc>().add(
                                    const RegisterReferralCodeCleared(),
                                  );
                                  _autoSaveDraft();
                                },
                                onContinueStep1: () => _submitStep1(context),
                                onCreateAccount: () => _submitStep2(context),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
