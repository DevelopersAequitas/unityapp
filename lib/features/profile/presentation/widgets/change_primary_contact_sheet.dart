import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../../core/cache/app_cache_keys.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../domain/entities/profile_entity.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';

enum PrimaryContactChangeType { email, phone }

class PrimaryContactChangeResult {
  final ProfileEntity updatedProfile;
  final String verifiedValue;
  final String? countryCode;

  const PrimaryContactChangeResult({
    required this.updatedProfile,
    required this.verifiedValue,
    this.countryCode,
  });
}

/// 2-step OTP verification bottom sheet to securely change the authenticated
/// user's primary Email (via Email OTP) or primary Phone (via WhatsApp OTP).
class ChangePrimaryContactSheet extends StatefulWidget {
  final PrimaryContactChangeType type;
  final String currentValue;
  final String initialCountryCode;
  final String initialCountryFlag;

  const ChangePrimaryContactSheet({
    super.key,
    required this.type,
    required this.currentValue,
    this.initialCountryCode = '+91',
    this.initialCountryFlag = '🇮🇳',
  });

  static Future<PrimaryContactChangeResult?> show(
    BuildContext context, {
    required PrimaryContactChangeType type,
    required String currentValue,
    String initialCountryCode = '+91',
    String initialCountryFlag = '🇮🇳',
  }) {
    ProfileBloc? profileBloc;
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    return showModalBottomSheet<PrimaryContactChangeResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) {
        final sheet = ChangePrimaryContactSheet(
          type: type,
          currentValue: currentValue,
          initialCountryCode: initialCountryCode,
          initialCountryFlag: initialCountryFlag,
        );
        if (profileBloc != null) {
          return BlocProvider<ProfileBloc>.value(
            value: profileBloc,
            child: sheet,
          );
        }
        return sheet;
      },
    );
  }

  @override
  State<ChangePrimaryContactSheet> createState() =>
      _ChangePrimaryContactSheetState();
}

class _ChangePrimaryContactSheetState extends State<ChangePrimaryContactSheet> {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
  );

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();

  late String _countryCode;
  late String _countryFlag;

  bool _isOtpStep = false;
  bool _isBusy = false;
  String? _inlineError;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  bool get _isEmail => widget.type == PrimaryContactChangeType.email;

  String get _normalizedNewEmail => _emailController.text.trim().toLowerCase();

  String get _rawPhoneDigits =>
      _phoneController.text.trim().replaceAll(RegExp(r'\D'), '');

  String get _fullE164Phone {
    final codeDigits = _countryCode.replaceAll(RegExp(r'\D'), '');
    final localDigits = _rawPhoneDigits;
    if (localDigits.isEmpty) return '';
    return '+$codeDigits$localDigits';
  }

  String get _displayTarget => _isEmail
      ? _normalizedNewEmail
      : '$_countryCode $_rawPhoneDigits'.trim();

  @override
  void initState() {
    super.initState();
    _countryCode = widget.initialCountryCode;
    _countryFlag = widget.initialCountryFlag;
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _otpFocusNode.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  String? _validateStepOneInput() {
    if (_isEmail) {
      final email = _normalizedNewEmail;
      if (email.isEmpty) {
        return 'Please enter your new email address';
      }
      if (!_emailRegex.hasMatch(email)) {
        return 'Please enter a valid email address';
      }
      if (email == widget.currentValue.trim().toLowerCase()) {
        return 'New email must be different from your current email';
      }
      return null;
    } else {
      final digits = _rawPhoneDigits;
      if (digits.isEmpty) {
        return 'Please enter your new phone number';
      }
      if (_countryCode == '+91' && digits.length != 10) {
        return 'Please enter a valid 10-digit mobile number';
      }
      if (digits.length < 7 || digits.length > 15) {
        return 'Please enter a valid phone number';
      }
      final currentDigits =
          widget.currentValue.replaceAll(RegExp(r'\D'), '');
      final newFullDigits = _fullE164Phone.replaceAll(RegExp(r'\D'), '');
      if (currentDigits.isNotEmpty &&
          (digits == currentDigits || newFullDigits == currentDigits)) {
        return 'New phone number must be different from your current number';
      }
      return null;
    }
  }

  String _extractCleanErrorMessage(Object e, String fallback) {
    if (e is ApiException) {
      final data = e.data;
      if (data is Map) {
        final errors = data['errors'];
        if (errors is Map && errors.isNotEmpty) {
          for (final value in errors.values) {
            if (value is List && value.isNotEmpty) {
              final m = value.first.toString().trim();
              if (m.isNotEmpty) return m;
            } else if (value != null) {
              final m = value.toString().trim();
              if (m.isNotEmpty) return m;
            }
          }
        }
        final m = (data['message'] ?? data['error'])?.toString().trim();
        if (m != null && m.isNotEmpty) return m;
      }
      if (e.message.trim().isNotEmpty) return e.message.trim();
    }
    final raw = e.toString().replaceFirst('Exception:', '').trim();
    return raw.isNotEmpty ? raw : fallback;
  }

  Future<void> _handleSendOtp({bool isResend = false}) async {
    if (_isBusy) return;
    final validationError = _validateStepOneInput();
    if (validationError != null) {
      setState(() => _inlineError = validationError);
      return;
    }
    if (!OfflineGuard.check(context, actionName: 'send verification OTP')) {
      return;
    }

    setState(() {
      _isBusy = true;
      _inlineError = null;
    });

    try {
      final repo = AppDependencies.instance.profileRepository;
      final String serverMsg;
      if (_isEmail) {
        serverMsg = await repo.requestEmailChangeOtp(_normalizedNewEmail);
      } else {
        serverMsg = await repo.requestPhoneChangeOtp(
          newPhone: _fullE164Phone,
          countryCode: _countryCode,
        );
      }

      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _isOtpStep = true;
        if (isResend) _otpController.clear();
      });
      _startResendCooldown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocusNode.requestFocus();
      });
      AppSnackBar.showSuccess(
        context,
        serverMsg.isNotEmpty
            ? serverMsg
            : (_isEmail
                ? 'Verification OTP sent to $_displayTarget'
                : 'WhatsApp OTP sent to $_displayTarget'),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _inlineError = _extractCleanErrorMessage(
          e,
          'Failed to send verification OTP. Please try again.',
        );
      });
    }
  }

  Future<void> _syncAuthCache({String? newEmail, String? newPhone}) async {
    try {
      final box = Hive.isBoxOpen(AppCacheBoxes.authBox)
          ? Hive.box(AppCacheBoxes.authBox)
          : await Hive.openBox(AppCacheBoxes.authBox);
      final rawUser = box.get(AppCacheKeys.authUser);
      if (rawUser is Map) {
        final updatedUser = Map<String, dynamic>.from(rawUser);
        if (newEmail != null && newEmail.isNotEmpty) {
          updatedUser['email'] = newEmail;
        }
        if (newPhone != null && newPhone.isNotEmpty) {
          updatedUser['phone'] = newPhone;
          updatedUser['mobile'] = newPhone;
        }
        await box.put(AppCacheKeys.authUser, updatedUser);
      }
      if (newEmail != null && newEmail.isNotEmpty) {
        await box.put(AppCacheKeys.lastActiveEmail, newEmail);
      }
    } catch (_) {}
  }

  Future<void> _handleVerifyOtp() async {
    if (_isBusy) return;
    final otp = _otpController.text.trim();
    if (otp.length < 4) {
      setState(() => _inlineError = 'Please enter the verification OTP');
      return;
    }
    if (!OfflineGuard.check(context, actionName: 'verify OTP')) return;

    setState(() {
      _isBusy = true;
      _inlineError = null;
    });

    ProfileBloc? profileBloc;
    try {
      profileBloc = context.read<ProfileBloc>();
    } catch (_) {}

    try {
      final repo = AppDependencies.instance.profileRepository;
      ProfileEntity effectiveProfile;

      if (_isEmail) {
        effectiveProfile = await repo.verifyEmailChangeOtp(
          newEmail: _normalizedNewEmail,
          otp: otp,
        );
        if ((effectiveProfile.email ?? '').trim().isEmpty) {
          effectiveProfile = effectiveProfile.copyWith(email: _normalizedNewEmail);
        }
        await _syncAuthCache(newEmail: _normalizedNewEmail);
      } else {
        effectiveProfile = await repo.verifyPhoneChangeOtp(
          newPhone: _fullE164Phone,
          countryCode: _countryCode,
          otp: otp,
        );
        if ((effectiveProfile.phone ?? '').trim().isEmpty) {
          effectiveProfile = effectiveProfile.copyWith(phone: _fullE164Phone);
        }
        await _syncAuthCache(newPhone: _fullE164Phone);
      }

      profileBloc?.add(ProfileLocallyUpdated(effectiveProfile));

      if (!mounted) return;
      final result = PrimaryContactChangeResult(
        updatedProfile: effectiveProfile,
        verifiedValue: _isEmail ? _normalizedNewEmail : _rawPhoneDigits,
        countryCode: _isEmail ? null : _countryCode,
      );
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _inlineError = _extractCleanErrorMessage(
          e,
          'Invalid or expired OTP. Please try again.',
        );
      });
    }
  }

  Future<void> _handleCloseAttempt() async {
    if (_isBusy) return;
    if (!_isOtpStep) {
      Navigator.of(context).pop();
      return;
    }

    final shouldClose = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Cancel Verification?'),
        content: const Text(
          'You have already requested an OTP. Are you sure you want to close?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Continue'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    if (shouldClose == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final textSecondary =
        isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final borderColor = isDark ? AppColor.darkBorder : const Color(0xFFE2E8F0);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final hasCurrent = widget.currentValue.trim().isNotEmpty;
    final actionVerb = hasCurrent ? 'Change' : 'Add';

    return PopScope(
      canPop: !_isOtpStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleCloseAttempt();
        }
      },
      child: SafeArea(
        top: false,
        minimum: EdgeInsets.only(
          bottom: MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: Container(
        padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + bottomInset),
        decoration: BoxDecoration(
          color: isDark ? AppColor.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_isOtpStep)
                    IconButton(
                      onPressed: _isBusy
                          ? null
                          : () => setState(() {
                                _isOtpStep = false;
                                _otpController.clear();
                                _inlineError = null;
                              }),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: textPrimary,
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (_isEmail
                              ? AppColor.primaryBlue
                              : const Color(0xFF25D366))
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _isEmail
                          ? Icons.mark_email_read_outlined
                          : Icons.chat_rounded,
                      color: _isEmail
                          ? AppColor.primaryBlue
                          : const Color(0xFF1EA855),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isOtpStep
                              ? (_isEmail
                                    ? 'Verify Email OTP'
                                    : 'Verify WhatsApp OTP')
                              : (_isEmail
                                    ? '$actionVerb Primary Email'
                                    : '$actionVerb Primary Phone'),
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w700,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _isOtpStep
                              ? (_isEmail
                                    ? 'Enter the verification code sent to $_displayTarget'
                                    : 'Enter the WhatsApp OTP sent to $_displayTarget')
                              : (_isEmail
                                    ? 'We will send an OTP to your new email to verify before updating.'
                                    : 'We will send a WhatsApp OTP to your new number to verify before updating.'),
                          style: AppTypography.bodySmall.copyWith(
                            color: textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isBusy ? null : _handleCloseAttempt,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (!_isOtpStep) ...[
                if (hasCurrent) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Text(
                          _isEmail ? 'Current Email: ' : 'Current Phone: ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            widget.currentValue,
                            style: TextStyle(
                              fontSize: 12,
                              color: textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (_isEmail)
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    enabled: !_isBusy,
                    onChanged: (_) {
                      if (_inlineError != null) {
                        setState(() => _inlineError = null);
                      }
                    },
                    onFieldSubmitted: (_) => _handleSendOtp(),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: textPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: 'New Primary Email',
                      hintText: 'name@company.com',
                      prefixIcon:
                          const Icon(Icons.email_outlined, size: 20),
                      filled: true,
                      fillColor: isDark
                          ? AppColor.darkBackground
                          : const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: AppColor.primaryBlue,
                          width: 1.5,
                        ),
                      ),
                    ),
                  )
                else
                  AppPhoneField(
                    controller: _phoneController,
                    label: 'New Primary Phone (WhatsApp)',
                    hintText: 'Enter mobile number',
                    countryCode: _countryCode,
                    flag: _countryFlag,
                    enabled: !_isBusy,
                    onCountryChanged: (picked) {
                      setState(() {
                        _countryCode = picked.dialCode;
                        _countryFlag = picked.flag;
                        _inlineError = null;
                      });
                    },
                    onChanged: (_) {
                      if (_inlineError != null) {
                        setState(() => _inlineError = null);
                      }
                    },
                    onSubmitted: (_) => _handleSendOtp(),
                  ),
              ] else ...[
                TextFormField(
                  controller: _otpController,
                  focusNode: _otpFocusNode,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  enabled: !_isBusy,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) {
                    if (_inlineError != null) {
                      setState(() => _inlineError = null);
                    }
                  },
                  onFieldSubmitted: (_) => _handleVerifyOtp(),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 8,
                    color: textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: '••••••',
                    hintStyle: TextStyle(
                      letterSpacing: 8,
                      color: textSecondary.withValues(alpha: 0.45),
                    ),
                    counterText: '',
                    filled: true,
                    fillColor: isDark
                        ? AppColor.darkBackground
                        : const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: AppColor.primaryBlue,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _isBusy
                          ? null
                          : () => setState(() {
                                _isOtpStep = false;
                                _otpController.clear();
                                _inlineError = null;
                              }),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        _isEmail ? 'Change email' : 'Change number',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColor.primaryBlue,
                        ),
                      ),
                    ),
                    if (_resendSeconds > 0)
                      Text(
                        'Resend OTP in ${_resendSeconds}s',
                        style: TextStyle(
                          fontSize: 12,
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    else
                      TextButton(
                        onPressed: _isBusy
                            ? null
                            : () => _handleSendOtp(isResend: true),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Resend OTP',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColor.primaryBlue,
                          ),
                        ),
                      ),
                  ],
                ),
              ],

              if (_inlineError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _inlineError!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColor.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],

              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isBusy
                      ? null
                      : (_isOtpStep ? _handleVerifyOtp : _handleSendOtp),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isOtpStep
                              ? (_isEmail
                                    ? 'Verify & Update Email'
                                    : 'Verify & Update Phone')
                              : (_isEmail
                                    ? 'Send Email OTP'
                                    : 'Send WhatsApp OTP'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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
}
