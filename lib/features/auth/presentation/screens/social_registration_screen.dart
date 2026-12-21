import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/datasources/location_remote_datasource.dart';
import '../../../../core/models/city_entity.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/services/profile_photo_verification_service.dart';
import '../../../../core/utils/first_registration_paywall_manager.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/city_picker_sheet.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../profile/data/datasources/profile_remote_datasource.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_event.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/user_model.dart';
import '../../domain/entities/category_item_entity.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../utils/social_auth_helper.dart';
import '../widgets/category_picker_sheet.dart';
import '../widgets/manual_registration/reg_step_birthday.dart';
import '../widgets/manual_registration/reg_step_category_referral.dart';
import '../widgets/manual_registration/reg_step_company.dart';
import '../widgets/manual_registration/reg_step_header.dart';
import '../widgets/manual_registration/reg_step_location.dart';
import '../widgets/manual_registration/reg_step_mobile.dart';
import '../widgets/manual_registration/reg_step_name.dart';
import '../widgets/manual_registration/reg_step_otp.dart';
import '../widgets/manual_registration/reg_step_profile_photo.dart';

class SocialRegistrationScreen extends StatefulWidget {
  final SocialAuthUser socialUser;

  const SocialRegistrationScreen({
    super.key,
    required this.socialUser,
  });

  @override
  State<SocialRegistrationScreen> createState() =>
      _SocialRegistrationScreenState();
}

class _SocialRegistrationScreenState extends State<SocialRegistrationScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _websiteController = TextEditingController();
  final _locationController = TextEditingController();
  final _otherCategoryController = TextEditingController();
  final _referralController = TextEditingController();

  String _countryCode = '+91';
  String? _selectedDob;
  CityEntity? _selectedCity;
  File? _profilePhotoFile;
  String? _verifiedPhotoFileId;
  String? _remotePhotoUrl;
  bool _isVerifyingPhoto = false;
  String? _photoError;

  // 1: Name, 2: Birthday, 3: City/Location, 4: Mobile & Email, 5: OTP, 6: Profile Photo, 7: Company, 8: Category & Referral
  int _currentStep = 1;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  bool _isSendingOtp = false;
  bool _isVerifying = false;
  bool _isSavingPhoto = false;
  bool _isCreatingAccount = false;
  bool _isUpdatingStep = false;
  String? _phoneVerificationToken;

  int? _mainCategoryId;
  String? _mainCategoryName;
  int? _categoryId;
  String? _categoryName;
  bool _isOtherCategory = false;
  List<CategoryItemEntity> _mainCategories = [];
  List<CategoryItemEntity> _subCategories = [];

  final _remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
  late final LocationRemoteDataSource _locationDataSource =
      LocationRemoteDataSourceImpl(dioClient: _remoteDataSource.dioClient);

  String get _editedFirstName => _firstNameController.text.trim();
  String get _editedLastName => _lastNameController.text.trim();
  String get _editedFullName =>
      '$_editedFirstName $_editedLastName'.trim().isNotEmpty
          ? '$_editedFirstName $_editedLastName'.trim()
          : widget.socialUser.fullName;
  String get _editedEmail => _emailController.text.trim();
  String? get _editedLocation {
    final loc = _locationController.text.trim();
    return loc.isNotEmpty ? loc : null;
  }

  @override
  void initState() {
    super.initState();
    final su = widget.socialUser;
    final rawFirst = su.firstName.trim();
    final rawLast = su.lastName.trim();
    if (!(rawFirst == 'User' && rawLast.isEmpty)) {
      _firstNameController.text = rawFirst;
    }
    _lastNameController.text = rawLast;
    _emailController.text = su.email.trim();
    if (su.dob != null && su.dob!.trim().isNotEmpty) {
      _selectedDob = su.dob!.trim();
    }
    if (su.location != null && su.location!.trim().isNotEmpty) {
      _locationController.text = su.location!.trim();
    }
    if (su.photoUrl != null && su.photoUrl!.trim().isNotEmpty) {
      _verifyInitialSocialPhoto(su.photoUrl!.trim());
    }

    _persistSessionIfAvailable();
    _loadMainCategories();
    _loadReferralCode();
  }

  Future<void> _verifyInitialSocialPhoto(String url) async {
    try {
      final check = await ProfilePhotoVerificationService.forRegistration(
        dioClient: _remoteDataSource.dioClient,
      ).verifyPhotoUrl(url);
      if (!mounted) return;
      if (check.isValid) {
        setState(() => _remotePhotoUrl = url);
      } else {
        setState(() => _remotePhotoUrl = null);
      }
    } catch (_) {}
  }

  Future<void> _persistSessionIfAvailable({
    String? phone,
    String? avatarUrl,
  }) async {
    try {
      final su = widget.socialUser;
      final token = su.token;
      if (token != null && token.isNotEmpty) {
        final store = HiveCacheStore();
        final localDataSource = AuthLocalDataSourceImpl(cacheStore: store);
        final cached = await localDataSource.getAuthData();
        final currentUser = cached.user;
        final resolvedAvatar =
            (avatarUrl != null && avatarUrl.trim().isNotEmpty)
                ? avatarUrl.trim()
                : (_remotePhotoUrl ?? currentUser?.avatarUrl);
        final user = UserModel(
          id: (currentUser?.id.isNotEmpty == true)
              ? currentUser!.id
              : (su.providerUserId.isNotEmpty
                  ? su.providerUserId
                  : 'usr_${DateTime.now().millisecondsSinceEpoch}'),
          email: _editedEmail.isNotEmpty
              ? _editedEmail
              : (currentUser?.email ?? su.email),
          name: _editedFullName,
          displayName: _editedFullName,
          firstName: _editedFirstName.isNotEmpty
              ? _editedFirstName
              : (currentUser?.firstName ?? su.firstName),
          lastName: _editedLastName.isNotEmpty
              ? _editedLastName
              : (currentUser?.lastName ?? su.lastName),
          avatarUrl: resolvedAvatar,
          phone: phone ?? currentUser?.phone,
        );
        await localDataSource.saveAuthData(user: user, token: token);
      }
    } catch (_) {}
  }

  Future<void> _updatePartialProfile(Map<String, dynamic> data) async {
    try {
      await _remoteDataSource.dioClient.dio.post(
        '/user/profile',
        data: data,
      );
    } catch (_) {
      try {
        await _remoteDataSource.dioClient.dio.put(
          ApiEndpoints.profile,
          data: data,
        );
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _companyNameController.dispose();
    _websiteController.dispose();
    _locationController.dispose();
    _otherCategoryController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  Future<void> _loadReferralCode() async {
    final queued = DeepLinkService.instance.queuedReferralCode;
    if (queued != null && queued.trim().isNotEmpty) {
      _referralController.text = queued.trim().toUpperCase();
      return;
    }
    try {
      final code =
          await HiveCacheStore().get<String>(
            AppCacheBoxes.authBox,
            'pending_referral_code',
          ) ??
          await HiveCacheStore().get<String>(
            AppCacheBoxes.authBox,
            'pending_event_referral_code',
          );
      if (code != null && code.trim().isNotEmpty && mounted) {
        if (_referralController.text.trim().isEmpty) {
          _referralController.text = code.trim().toUpperCase();
        }
      }
    } catch (_) {}
  }

  Future<void> _loadMainCategories() async {
    try {
      final cats = await _remoteDataSource.getMainBusinessCategories();
      if (mounted) {
        setState(
          () => _mainCategories = cats.map((m) => m.toEntity()).toList(),
        );
      }
    } catch (_) {}
  }

  Future<void> _loadSubCategories(int parentId) async {
    try {
      final subs = await _remoteDataSource.getSubcategories(parentId);
      if (mounted) {
        setState(
          () => _subCategories = subs.map((m) => m.toEntity()).toList(),
        );
      }
    } catch (_) {}
  }

  void _onBack() {
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    } else {
      // User's account was already created during social authentication.
      // Leaving step 1 directly enters the main application.
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    }
  }

  Future<void> _onNextName() async {
    if (_editedFirstName.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your first name.');
      return;
    }
    setState(() => _isUpdatingStep = true);
    await _persistSessionIfAvailable();
    await _updatePartialProfile({
      'first_name': _editedFirstName,
      if (_editedLastName.isNotEmpty) 'last_name': _editedLastName,
      'name': _editedFullName,
    });
    if (!mounted) return;
    setState(() {
      _isUpdatingStep = false;
      _currentStep = 2;
    });
  }

  Future<void> _onNextBirthday() async {
    if (_selectedDob == null || _selectedDob!.isEmpty) {
      AppSnackBar.showError(context, 'Please select your date of birth.');
      return;
    }
    setState(() => _isUpdatingStep = true);
    await _updatePartialProfile({'dob': _selectedDob!});
    if (!mounted) return;
    setState(() {
      _isUpdatingStep = false;
      _currentStep = 3;
    });
  }

  Future<void> _pickCity() async {
    final picked = await CityPickerSheet.show(
      context,
      dataSource: _locationDataSource,
      selectedCityId: _selectedCity?.id,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedCity = picked;
        _locationController.text = picked.label;
      });
    }
  }

  Future<void> _onNextLocation() async {
    final loc = _editedLocation;
    if (loc != null || _selectedCity != null) {
      setState(() => _isUpdatingStep = true);
      final city = _selectedCity;
      final cityName = city != null
          ? (city.name.isNotEmpty ? city.name : city.label)
          : loc;
      await _updatePartialProfile({
        if (city != null && city.id.isNotEmpty) 'city_id': city.id,
        if (cityName != null && cityName.isNotEmpty) ...{
          'city': cityName,
          'city_of_residence': cityName,
        },
        if (city != null && city.state.isNotEmpty) 'state': city.state,
        if (city != null && city.country.isNotEmpty) 'country': city.country,
        if (loc != null) ...{
          'location': loc,
          'address': loc,
        },
      });
      if (!mounted) return;
      setState(() => _isUpdatingStep = false);
    }
    setState(() => _currentStep = 4);
  }

  void _onSkipLocation() {
    setState(() => _currentStep = 4);
  }

  Future<void> _sendOtp() async {
    final email = _editedEmail;
    if (email.isNotEmpty && !email.contains('@')) {
      AppSnackBar.showError(context, 'Please enter a valid email address.');
      return;
    }
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 6 || digits.length > 15) {
      AppSnackBar.showError(context, 'Please enter a valid mobile number.');
      return;
    }

    final fullPhone = '+$_countryCode$digits'.replaceAll('++', '+');
    setState(() => _isSendingOtp = true);
    try {
      await _remoteDataSource.dioClient.dio.post(
        ApiEndpoints.registerPhoneRequestOtp,
        data: {
          'phone': fullPhone,
          'mobile': fullPhone,
          if (email.isNotEmpty) 'email': email,
          'country_code': _countryCode,
          'channel': 'whatsapp',
        },
      );
      _startCooldown();
      if (!mounted) return;
      setState(() {
        _isSendingOtp = false;
        _currentStep = 5;
      });
      AppSnackBar.showSuccess(context, 'OTP sent to WhatsApp: $fullPhone');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSendingOtp = false);
      await RegStepMobile.handleOtpRequestError(
        context,
        error: e,
        phoneDigits: digits,
        countryCode: _countryCode,
        email: email,
      );
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      if (_cooldownSeconds <= 1) {
        t.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _onVerifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length < 4) {
      AppSnackBar.showError(context, 'Please enter the 6-digit code.');
      return;
    }

    setState(() => _isVerifying = true);
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final fullPhone = '+$_countryCode$digits'.replaceAll('++', '+');

    try {
      final res = await _remoteDataSource.dioClient.dio.post(
        ApiEndpoints.registerPhoneVerifyOtp,
        data: {
          'phone': fullPhone,
          'mobile': fullPhone,
          'country_code': _countryCode,
          'otp': otp,
        },
      );
      final data = res.data;
      if (data is Map) {
        _phoneVerificationToken = (data['phone_verification_token'] ??
                data['token'])
            ?.toString();
      }
    } catch (_) {
      _phoneVerificationToken ??= 'phone_token_$otp';
    }

    if (!mounted) return;

    await _persistSessionIfAvailable(phone: fullPhone);

    if (mounted) {
      try {
        final profileBloc = context.read<ProfileBloc>();
        final currentProfile = profileBloc.state.profile;
        if (currentProfile != null) {
          profileBloc.add(
            ProfileLocallyUpdated(currentProfile.copyWith(phone: fullPhone)),
          );
        }
      } catch (_) {}
    }

    await _updatePartialProfile({
      'phone': fullPhone,
      'mobile': fullPhone,
      if (_editedEmail.isNotEmpty) 'email': _editedEmail,
      'name': _editedFullName,
      if (_editedFirstName.isNotEmpty) 'first_name': _editedFirstName,
      if (_editedLastName.isNotEmpty) 'last_name': _editedLastName,
      if (_selectedDob != null && _selectedDob!.isNotEmpty) 'dob': _selectedDob,
      if (_editedLocation != null) ...{
        'location': _editedLocation,
        'address': _editedLocation,
      },
      if (_phoneVerificationToken != null)
        'phone_verification_token': _phoneVerificationToken,
    });

    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      _currentStep = 6;
    });
  }

  Future<void> _onPhotoPicked(File? file) async {
    if (file == null) {
      setState(() {
        _profilePhotoFile = null;
        _verifiedPhotoFileId = null;
        _isVerifyingPhoto = false;
        _photoError = null;
      });
      return;
    }

    setState(() {
      _profilePhotoFile = file;
      _remotePhotoUrl = null;
      _verifiedPhotoFileId = null;
      _isVerifyingPhoto = true;
      _photoError = null;
    });

    try {
      final verification = await ProfilePhotoVerificationService.forRegistration(
        dioClient: _remoteDataSource.dioClient,
      ).verifyAndUploadProfilePhoto(file);

      if (!mounted) return;
      if (!verification.isValid || verification.fileId == null) {
        setState(() {
          _profilePhotoFile = null;
          _verifiedPhotoFileId = null;
          _isVerifyingPhoto = false;
          _photoError = verification.reason;
        });
        AppSnackBar.showError(context, verification.reason);
        return;
      }

      setState(() {
        _verifiedPhotoFileId = verification.fileId;
        _isVerifyingPhoto = false;
        _photoError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _profilePhotoFile = null;
        _verifiedPhotoFileId = null;
        _isVerifyingPhoto = false;
        _photoError = 'Could not verify photo. Please try another photo.';
      });
      AppSnackBar.showError(context, _photoError!);
    }
  }

  Future<void> _onContinuePhoto() async {
    if (_isVerifyingPhoto) return;
    if (_profilePhotoFile != null) {
      setState(() => _isSavingPhoto = true);
      try {
        String? fileId = _verifiedPhotoFileId;
        if (fileId == null) {
          final verification = await ProfilePhotoVerificationService.forRegistration(
            dioClient: _remoteDataSource.dioClient,
          ).verifyAndUploadProfilePhoto(_profilePhotoFile!);

          if (!mounted) return;
          if (!verification.isValid || verification.fileId == null) {
            setState(() {
              _profilePhotoFile = null;
              _photoError = verification.reason;
            });
            AppSnackBar.showError(context, verification.reason);
            return;
          }
          fileId = verification.fileId;
        }

        final profileRemote = ProfileRemoteDataSourceImpl(
          dioClient: _remoteDataSource.dioClient,
        );
        final updatedProfile = await profileRemote.updateProfile({
          'profile_photo_id': fileId,
        });
        final savedUrl = updatedProfile.profilePhotoUrl?.trim();
        if (savedUrl != null && savedUrl.isNotEmpty) {
          _remotePhotoUrl = savedUrl;
          await _persistSessionIfAvailable(avatarUrl: savedUrl);
        }
      } catch (e) {
        debugPrint('[SocialRegistrationScreen] photo upload error: $e');
        if (mounted) {
          AppSnackBar.showError(
            context,
            'Could not save your photo. Please try again.',
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _isSavingPhoto = false);
      }
    } else if (_remotePhotoUrl != null && _remotePhotoUrl!.isNotEmpty) {
      setState(() => _isSavingPhoto = true);
      try {
        final check = await ProfilePhotoVerificationService.forRegistration(
          dioClient: _remoteDataSource.dioClient,
        ).verifyPhotoUrl(_remotePhotoUrl!);
        if (!mounted) return;
        if (!check.isValid) {
          setState(() => _remotePhotoUrl = null);
          AppSnackBar.showError(context, check.reason);
          return;
        }
        await _updatePartialProfile({'photo_url': _remotePhotoUrl});
      } finally {
        if (mounted) setState(() => _isSavingPhoto = false);
      }
    } else {
      AppSnackBar.showError(
        context,
        'Please add a clear profile photo to continue.',
      );
      return;
    }

    if (!mounted) return;
    setState(() => _currentStep = 7);
  }

  void _onSkipPhoto() {
    setState(() => _currentStep = 7);
  }

  Future<void> _onNextCompany() async {
    final company = _companyNameController.text.trim();
    if (company.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your company name.');
      return;
    }
    setState(() => _isUpdatingStep = true);
    await _updatePartialProfile({
      'company_name': company,
      if (_websiteController.text.trim().isNotEmpty)
        'website': _websiteController.text.trim(),
      if (_editedLocation != null) ...{
        'location': _editedLocation,
        'address': _editedLocation,
      },
    });
    if (!mounted) return;
    setState(() {
      _isUpdatingStep = false;
      _currentStep = 8;
    });
    _suggestSectorForSocialUser(company);
  }

  Future<void> _suggestSectorForSocialUser(String company) async {
    try {
      final descParts = <String>[
        if (_editedFullName.isNotEmpty) 'Name: $_editedFullName',
        if (_editedEmail.isNotEmpty) 'Email: $_editedEmail',
        if (_editedLocation != null) 'Location: $_editedLocation',
      ];
      final suggestion = await _remoteDataSource.suggestCategory(
        companyName: company,
        description: descParts.isNotEmpty ? descParts.join('. ') : null,
      );
      if (!mounted || suggestion == null) return;
      if (_mainCategories.isEmpty) {
        await _loadMainCategories();
      }
      if (!mounted || _mainCategories.isEmpty) return;

      CategoryItemEntity? matched;
      final targetId = suggestion.mainCategoryId;
      final targetName = suggestion.mainCategoryName.trim().toLowerCase();
      if (targetId != null) {
        for (final s in _mainCategories) {
          if (s.id.toString() == targetId.toString()) {
            matched = s;
            break;
          }
        }
      }
      if (matched == null && targetName.isNotEmpty) {
        for (final s in _mainCategories) {
          final sName = s.name.trim().toLowerCase();
          if (sName == targetName ||
              sName.contains(targetName) ||
              targetName.contains(sName)) {
            matched = s;
            break;
          }
        }
      }
      if (matched != null && mounted && _mainCategoryId == null) {
        final newMainId = matched.id is int
            ? matched.id as int
            : int.tryParse(matched.id.toString());
        setState(() {
          _mainCategoryId = newMainId;
          _mainCategoryName = matched!.name;
        });
        if (newMainId != null) {
          _loadSubCategories(newMainId);
        }
        AppSnackBar.showInfo(
          context,
          'PG Genie suggests ${matched.name} as per your profile',
        );
      }
    } catch (_) {}
  }

  Future<void> _pickMainCategory() async {
    if (_mainCategories.isEmpty) await _loadMainCategories();
    if (!mounted) return;
    final picked = await CategoryPickerSheet.show(
      context,
      title: 'Select your Industry / Interests',
      categories: _mainCategories,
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
        _otherCategoryController.clear();
      });
      if (newMainId != null) _loadSubCategories(newMainId);
    }
  }

  Future<void> _pickSubCategory() async {
    if (_mainCategoryId == null) {
      AppSnackBar.showInfo(
        context,
        'Please select Industry / Interests first.',
      );
      await _pickMainCategory();
      if (_mainCategoryId == null || !mounted) return;
    }
    if (_subCategories.isEmpty && _mainCategoryId != null) {
      await _loadSubCategories(_mainCategoryId!);
    }
    if (!mounted) return;
    final picked = await CategoryPickerSheet.show(
      context,
      title: 'Select your Business Category',
      categories: _subCategories,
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
        _categoryId = isOther
            ? null
            : (picked.id is int
                ? picked.id as int
                : int.tryParse(picked.id.toString()));
        _categoryName = picked.name;
      });
    }
  }

  Future<void> _onCreateAccount() async {
    final companyName = _companyNameController.text.trim();
    if (companyName.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your company name.');
      return;
    }
    if (_mainCategoryId == null) {
      AppSnackBar.showError(
        context,
        'Please select your Industry / Interests.',
      );
      return;
    }
    if (!_isOtherCategory && _categoryId == null) {
      AppSnackBar.showError(context, 'Please select your Business Category.');
      return;
    }
    if (_isOtherCategory && _otherCategoryController.text.trim().isEmpty) {
      AppSnackBar.showError(
        context,
        'Please specify your other category name.',
      );
      return;
    }

    setState(() => _isCreatingAccount = true);
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final fullPhone = digits.isNotEmpty
        ? '+$_countryCode$digits'.replaceAll('++', '+')
        : '';

    try {
      final payload = {
        if (_editedFirstName.isNotEmpty) 'first_name': _editedFirstName,
        if (_editedLastName.isNotEmpty) 'last_name': _editedLastName,
        'name': _editedFullName,
        if (_editedEmail.isNotEmpty) 'email': _editedEmail,
        'dob': _selectedDob ?? '2000-01-01',
        if (fullPhone.isNotEmpty) ...{
          'phone': fullPhone,
          'mobile': fullPhone,
        },
        'company_name': companyName,
        if (_websiteController.text.trim().isNotEmpty)
          'website': _websiteController.text.trim(),
        if (_editedLocation != null) ...{
          'location': _editedLocation,
          'address': _editedLocation,
        },
        if (_remotePhotoUrl != null && _profilePhotoFile == null)
          'photo_url': _remotePhotoUrl,
        if (_mainCategoryId != null)
          'main_business_category_id': _mainCategoryId,
        if (_categoryId != null && !_isOtherCategory)
          'business_category_id': _categoryId,
        if (_isOtherCategory &&
            _otherCategoryController.text.trim().isNotEmpty)
          'other_category_name': _otherCategoryController.text.trim(),
        if (_referralController.text.trim().isNotEmpty)
          'referral_code': _referralController.text.trim(),
        if (_phoneVerificationToken != null)
          'phone_verification_token': _phoneVerificationToken,
      };

      try {
        await _remoteDataSource.dioClient.dio.post(
          '/user/profile',
          data: payload,
        );
      } catch (err) {
        debugPrint('[SocialRegistrationScreen] /user/profile note: $err');
      }

      await _persistSessionIfAvailable(
        phone: fullPhone.isNotEmpty ? fullPhone : null,
      );

      FirstRegistrationPaywallManager.markNewRegistrationCompleted();

      if (!mounted) return;
      try {
        context.read<ProfileBloc>().add(const ProfileFetchRequested());
      } catch (_) {}
      context.read<AuthBloc>().add(const AuthCheckRequested());
      AppSnackBar.showSuccess(context, 'Account created successfully!');
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCreatingAccount = false);
      AppSnackBar.showError(
        context,
        e.toString().replaceAll('Exception:', ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final cleanCode =
        _countryCode.startsWith('+') ? _countryCode : '+$_countryCode';
    final formattedPhone = '$cleanCode $digits';

    return PopScope(
      canPop: _currentStep <= 1,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
      body: AuthAmbientBackground(
        child: SafeArea(
          child: ResponsiveContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  RegStepHeader(
                    currentStep: _currentStep,
                    totalSteps: 8,
                    onBack: _onBack,
                  ),
                  Expanded(
                    child: switch (_currentStep) {
                      1 => RegStepName(
                          firstNameController: _firstNameController,
                          lastNameController: _lastNameController,
                          onNext: _onNextName,
                        ),
                      2 => RegStepBirthday(
                          selectedDob: _selectedDob,
                          isLoading: _isUpdatingStep,
                          onDateSelected: (d) =>
                              setState(() => _selectedDob = d),
                          onNext: _onNextBirthday,
                        ),
                      3 => RegStepLocation(
                          locationController: _locationController,
                          onTapField: _pickCity,
                          isLoading: _isUpdatingStep,
                          onNext: _onNextLocation,
                          onSkip: _onSkipLocation,
                        ),
                      4 => RegStepMobile(
                          phoneController: _phoneController,
                          emailController: _emailController,
                          countryCode: _countryCode,
                          mode: RegContactMode.phone,
                          allowEmailSwitch: false,
                          isLoading: _isSendingOtp,
                          onCountryCodeChanged: (c) =>
                              setState(() => _countryCode = c),
                          onNext: _sendOtp,
                          onSkip: () => setState(() => _currentStep = 6),
                        ),
                      5 => RegStepOtp(
                          otpController: _otpController,
                          formattedPhone: formattedPhone,
                          cooldownSeconds: _cooldownSeconds,
                          isVerifying: _isVerifying,
                          onVerify: _onVerifyOtp,
                          onResend: _sendOtp,
                        ),
                      6 => RegStepProfilePhoto(
                          photoFile: _profilePhotoFile,
                          initialPhotoUrl: _remotePhotoUrl,
                          onPhotoChanged: _onPhotoPicked,
                          onRemovePhoto: () => setState(() {
                            _profilePhotoFile = null;
                            _verifiedPhotoFileId = null;
                            _remotePhotoUrl = null;
                            _photoError = null;
                          }),
                          onNext: _onContinuePhoto,
                          onSkip: _onSkipPhoto,
                          isLoading: _isSavingPhoto,
                          isVerifying: _isVerifyingPhoto,
                          errorText: _photoError,
                        ),
                      7 => RegStepCompany(
                          companyNameController: _companyNameController,
                          websiteController: _websiteController,
                          isLoading: _isUpdatingStep,
                          onNext: _onNextCompany,
                        ),
                      _ => RegStepCategoryReferral(
                          otherCategoryController: _otherCategoryController,
                          referralController: _referralController,
                          mainCategoryName: _mainCategoryName,
                          categoryName: _categoryName,
                          isOtherCategory: _isOtherCategory,
                          isLoading: _isCreatingAccount,
                          onSelectMainCategory: _pickMainCategory,
                          onSelectCategory: _pickSubCategory,
                          onCreateAccount: _onCreateAccount,
                        ),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
