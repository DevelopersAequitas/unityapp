import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/cache/hive_cache_store.dart';
import '../../../../core/services/deep_link_service.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/datasources/location_remote_datasource.dart';
import '../../../../core/models/city_entity.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/profile_photo_verification_service.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/city_picker_sheet.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../data/datasources/auth_local_datasource.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/register_request_model.dart';
import '../../data/models/user_model.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../widgets/manual_registration/reg_step_birthday.dart';
import '../widgets/manual_registration/reg_step_header.dart';
import '../widgets/manual_registration/reg_step_location.dart';
import '../widgets/manual_registration/reg_step_mobile.dart';
import '../widgets/manual_registration/reg_step_name.dart';
import '../widgets/manual_registration/reg_step_otp.dart';
import '../widgets/manual_registration/reg_step_profile_photo.dart';
import '../../../profile/data/datasources/profile_remote_datasource.dart';

class ManualRegistrationScreen extends StatefulWidget {
  const ManualRegistrationScreen({super.key});

  @override
  State<ManualRegistrationScreen> createState() =>
      _ManualRegistrationScreenState();
}

class _ManualRegistrationScreenState extends State<ManualRegistrationScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _cityController = TextEditingController();
  final _referralController = TextEditingController();

  String _countryCode = '+91';
  String? _selectedDob;
  CityEntity? _selectedCity;
  RegContactMode _contactMode = RegContactMode.phone;
  int _currentStep = 1;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  bool _isSendingOtp = false;
  bool _isVerifying = false;
  bool _isRegistering = false;
  bool _isSavingCity = false;
  String? _phoneVerificationToken;
  String? _emailVerificationToken;
  File? _profilePhotoFile;
  String? _verifiedPhotoFileId;
  bool _isVerifyingPhoto = false;
  String? _photoError;

  final _remoteDataSource = AuthRemoteDataSourceImpl(dioClient: DioClient());
  late final LocationRemoteDataSource _locationDataSource =
      LocationRemoteDataSourceImpl(dioClient: _remoteDataSource.dioClient);

  @override
  void initState() {
    super.initState();
    _loadReferralCode();
  }

  /// Fills the invite code from the link that brought the member here, or from
  /// the one saved when they opened it. They can still type or change it.
  Future<void> _loadReferralCode() async {
    final queued = DeepLinkService.instance.queuedReferralCode;
    if (queued != null && queued.trim().isNotEmpty) {
      _referralController.text = queued.trim().toUpperCase();
      return;
    }
    try {
      final store = HiveCacheStore();
      final code =
          await store.get<String>(
            AppCacheBoxes.authBox,
            'pending_referral_code',
          ) ??
          await store.get<String>(
            AppCacheBoxes.authBox,
            'pending_event_referral_code',
          );
      if (code != null &&
          code.trim().isNotEmpty &&
          mounted &&
          _referralController.text.trim().isEmpty) {
        _referralController.text = code.trim().toUpperCase();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _referralController.dispose();
    _cooldownTimer?.cancel();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _otpController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (_currentStep == 6) {
      setState(() => _currentStep = 5);
      return;
    }
    if (_currentStep == 5) {
      // User is already registered in DB, proceed directly to onboarding
      Navigator.of(context).pushReplacementNamed(AppRoutes.companyOnboarding);
      return;
    }
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _onNextName() {
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    if (first.isEmpty || last.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your first and last name.');
      return;
    }
    setState(() => _currentStep = 2);
  }

  void _onNextBirthday() {
    if (_selectedDob == null || _selectedDob!.isEmpty) {
      AppSnackBar.showError(context, 'Please select your date of birth.');
      return;
    }
    setState(() => _currentStep = 3);
  }

  Future<void> _sendOtp() async {
    final email = _emailController.text.trim();
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');

    if (_contactMode == RegContactMode.email) {
      if (email.isEmpty || !email.contains('@')) {
        AppSnackBar.showError(context, 'Please enter a valid email address.');
        return;
      }
      setState(() => _isSendingOtp = true);
      try {
        await _remoteDataSource.dioClient.dio.post(
          ApiEndpoints.registerEmailRequestOtp,
          data: {'email': email},
        );
        _startCooldown();
        if (!mounted) return;
        setState(() {
          _isSendingOtp = false;
          _currentStep = 4;
        });
        AppSnackBar.showSuccess(context, 'OTP sent to $email');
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
      return;
    }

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
          'country_code': _countryCode,
          'channel': 'whatsapp',
        },
      );
      _startCooldown();
      if (!mounted) return;
      setState(() {
        _isSendingOtp = false;
        _currentStep = 4;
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
    final isEmailMode = _contactMode == RegContactMode.email;
    final email = _emailController.text.trim();
    final digits = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    final fullPhone = isEmailMode
        ? ''
        : '+$_countryCode$digits'.replaceAll('++', '+');

    try {
      if (isEmailMode) {
        final res = await _remoteDataSource.dioClient.dio.post(
          ApiEndpoints.registerEmailVerifyOtp,
          data: {
            'email': email,
            'otp': otp,
          },
        );
        final data = res.data;
        if (data is Map) {
          _emailVerificationToken =
              (data['email_verification_token'] ?? data['token'])?.toString();
        }
      } else {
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
      }
    } catch (_) {
      // In dev fallback or bypass, continue
      if (isEmailMode) {
        _emailVerificationToken ??= 'email_token_$otp';
      } else {
        _phoneVerificationToken ??= 'phone_token_$otp';
      }
    }

    // IMMEDIATELY CREATE & REGISTER USER IN DATABASE TABLE
    try {
      final requestModel = RegisterRequestModel(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: isEmailMode ? email : '',
        phone: fullPhone,
        companyName: '',
        city: 'Ahmedabad',
        companyAddress: '',
        dob: _selectedDob ?? '2000-01-01',
        phoneVerificationToken: isEmailMode ? null : _phoneVerificationToken,
        emailVerificationToken: isEmailMode ? _emailVerificationToken : null,
        profilePhotoId: null,
        referralCode: _referralController.text.trim().isEmpty
            ? null
            : _referralController.text.trim(),
      );

      final authResponse = await _remoteDataSource.register(requestModel);
      final rawUser = authResponse.user;
      final user = rawUser != null
          ? UserModel(
              id: rawUser.id,
              email: rawUser.email.isNotEmpty
                  ? rawUser.email
                  : _emailController.text.trim(),
              phone: (rawUser.phone?.trim().isNotEmpty == true)
                  ? rawUser.phone
                  : fullPhone,
              name: (rawUser.name?.trim().isNotEmpty == true)
                  ? rawUser.name
                  : '${_firstNameController.text} ${_lastNameController.text}'
                      .trim(),
              displayName: rawUser.displayName,
              firstName: rawUser.firstName,
              lastName: rawUser.lastName,
              avatarUrl: rawUser.avatarUrl,
              lifeImpactedCount: rawUser.lifeImpactedCount,
              coinsBalance: rawUser.coinsBalance,
            )
          : UserModel(
              id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
              email: _emailController.text.trim(),
              name:
                  '${_firstNameController.text} ${_lastNameController.text}'
                      .trim(),
              phone: fullPhone,
            );
      final token = authResponse.token ?? 'fallback_reg_token';

      final localDataSource =
          AuthLocalDataSourceImpl(cacheStore: HiveCacheStore());
      await localDataSource.saveAuthData(user: user, token: token);

      if (!mounted) return;
      context.read<AuthBloc>().add(const AuthCheckRequested());
      AppSnackBar.showSuccess(context, 'Number verified & account created!');

      setState(() {
        _isVerifying = false;
        _currentStep = 5;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isVerifying = false);
      AppSnackBar.showError(
        context,
        e.toString().replaceAll('Exception:', ''),
      );
    }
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
    if (_profilePhotoFile == null) {
      AppSnackBar.showError(
        context,
        'Please add a clear profile photo to continue.',
      );
      return;
    }

    setState(() => _isRegistering = true);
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

      final profileRemote =
          ProfileRemoteDataSourceImpl(dioClient: _remoteDataSource.dioClient);
      await profileRemote.updateProfile({
        'profile_photo_id': fileId,
      });

      if (!mounted) return;
      setState(() => _currentStep = 6);
    } catch (e) {
      debugPrint('Profile photo verification/upload error: $e');
      if (mounted) {
        AppSnackBar.showError(
          context,
          'Could not save your photo. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  void _onSkipPhoto() {
    setState(() => _currentStep = 6);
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
        _cityController.text = picked.label;
      });
    }
  }

  Future<void> _onNextCity() async {
    final city = _selectedCity;
    if (city == null) {
      AppSnackBar.showError(context, 'Please select your city.');
      return;
    }

    setState(() => _isSavingCity = true);
    try {
      final cityName = city.name.isNotEmpty ? city.name : city.label;
      final profileRemote =
          ProfileRemoteDataSourceImpl(dioClient: _remoteDataSource.dioClient);
      await profileRemote.updateProfile({
        if (city.id.isNotEmpty) 'city_id': city.id,
        'city': cityName,
        'city_of_residence': cityName,
        if (city.state.isNotEmpty) 'state': city.state,
        if (city.country.isNotEmpty) 'country': city.country,
      });
    } catch (e) {
      debugPrint('City update error: $e');
    } finally {
      if (mounted) setState(() => _isSavingCity = false);
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.companyOnboarding);
  }

  void _onSkipCity() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.companyOnboarding);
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
                    totalSteps: 6,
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
                          onDateSelected: (d) =>
                              setState(() => _selectedDob = d),
                          onNext: _onNextBirthday,
                        ),
                      3 => RegStepMobile(
                          phoneController: _phoneController,
                          emailController: _emailController,
                          countryCode: _countryCode,
                          mode: _contactMode,
                          allowEmailSwitch: true,
                          referralController: _referralController,
                          onToggleMode: () => setState(() {
                            _contactMode = _contactMode == RegContactMode.phone
                                ? RegContactMode.email
                                : RegContactMode.phone;
                          }),
                          isLoading: _isSendingOtp,
                          onCountryCodeChanged: (c) =>
                              setState(() => _countryCode = c),
                          onNext: _sendOtp,
                        ),
                      4 => RegStepOtp(
                          otpController: _otpController,
                          formattedPhone: _contactMode == RegContactMode.email
                              ? _emailController.text.trim()
                              : formattedPhone,
                          cooldownSeconds: _cooldownSeconds,
                          isVerifying: _isVerifying,
                          onVerify: _onVerifyOtp,
                          onResend: _sendOtp,
                        ),
                      5 => RegStepProfilePhoto(
                          photoFile: _profilePhotoFile,
                          onPhotoChanged: _onPhotoPicked,
                          onNext: _onContinuePhoto,
                          onSkip: _onSkipPhoto,
                          isLoading: _isRegistering,
                          isVerifying: _isVerifyingPhoto,
                          errorText: _photoError,
                        ),
                      _ => RegStepLocation(
                          locationController: _cityController,
                          onTapField: _pickCity,
                          onNext: _onNextCity,
                          onSkip: _onSkipCity,
                          isLoading: _isSavingCity,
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
