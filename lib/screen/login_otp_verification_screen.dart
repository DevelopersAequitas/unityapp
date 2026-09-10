import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'dart:io';
import 'dart:async';
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

/// LoginOtpVerificationScreen - Modern OTP verification screen for login
///
/// This screen is shown after user requests OTP for login.
/// User enters 4-digit OTP to complete the login process.
class LoginOtpVerificationScreen extends StatefulWidget {
  final String emailOrPhone;

  const LoginOtpVerificationScreen({super.key, required this.emailOrPhone});

  @override
  State<LoginOtpVerificationScreen> createState() =>
      _LoginOtpVerificationScreenState();
}

class _LoginOtpVerificationScreenState
    extends State<LoginOtpVerificationScreen> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  bool get _isEmail => widget.emailOrPhone.contains('@');

  // OTP Controllers for 4 boxes
  final List<TextEditingController> _otpControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  // Focus Nodes for 4 boxes
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  // Track OTP values
  final List<String> _otpValues = ['', '', '', ''];

  Timer? _timer;
  int _secondsRemaining = 30;
  int _resendAttempts = 0;

  int get _nextTimerDuration => _resendAttempts >= 1 ? 60 : 30;

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes > 0) {
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
    return '${seconds}s';
  }

  String get _formattedTarget {
    if (_isEmail) return widget.emailOrPhone;
    final raw = widget.emailOrPhone.replaceAll(RegExp(r'[^\d]'), '');
    if (raw.startsWith('91') && raw.length == 12) {
      return '+91 ${raw.substring(2, 7)} ${raw.substring(7)}';
    }
    if (raw.length == 10) {
      return '+91 ${raw.substring(0, 5)} ${raw.substring(5)}';
    }
    return widget.emailOrPhone.startsWith('+')
        ? widget.emailOrPhone
        : '+${widget.emailOrPhone}';
  }

  void _startTimer([int? seconds]) {
    _timer?.cancel();
    final duration = seconds ?? (_resendAttempts >= 1 ? 60 : 30);
    setState(() {
      _secondsRemaining = duration;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  @override
  void initState() {
    super.initState();
    _startTimer(30);
    // Auto-focus first OTP field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _otpFocusNodes[0].requestFocus();
          _otpControllers[0].selection = TextSelection.fromPosition(
            const TextPosition(offset: 1),
          );
        }
      });
    });

    // Add listeners to focus nodes to select all / place cursor before space
    for (int i = 0; i < 4; i++) {
      _otpControllers[i].text = ' '; // Initialize with space placeholder
      _otpFocusNodes[i].addListener(() {
        if (mounted) {
          if (_otpFocusNodes[i].hasFocus) {
            if (_otpControllers[i].text == ' ') {
              _otpControllers[i].selection = TextSelection.fromPosition(
                const TextPosition(offset: 1),
              );
            }
          }
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var focusNode in _otpFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  /// Validates complete OTP
  String? _validateOtp() {
    String otp = _otpValues.join('');
    if (otp.length != 4) {
      return 'Please enter complete OTP';
    }
    return null;
  }

  /// Gets complete OTP string
  String get _completeOtp => _otpValues.join('');

  /// Handles verify OTP button press
  void _handleVerifyOtp() {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      // Focus first empty box
      for (int i = 0; i < 4; i++) {
        if (_otpValues[i].isEmpty) {
          _otpFocusNodes[i].requestFocus();
          break;
        }
      }
      return;
    }

    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    // Get device name
    String deviceName = 'mobile';
    try {
      deviceName = Platform.operatingSystem;
    } catch (e) {
      deviceName = 'mobile';
    }

    // Dispatch OtpVerified event to LoginBloc
    context.read<LoginBloc>().add(
      OtpVerified(
        emailOrPhone: widget.emailOrPhone,
        otp: _completeOtp,
        deviceName: deviceName,
      ),
    );
  }

  /// Handles resend OTP
  void _handleResendOtp() {
    if (_secondsRemaining > 0) return;

    _resendAttempts++;
    _startTimer(_nextTimerDuration);

    // Clear all OTP fields (reset to space placeholder)
    for (int i = 0; i < 4; i++) {
      _otpControllers[i].text = ' ';
      _otpValues[i] = '';
    }
    // Focus first box
    _otpFocusNodes[0].requestFocus();
    // Dispatch OtpRequested event to resend OTP
    context.read<LoginBloc>().add(
      OtpRequested(emailOrPhone: widget.emailOrPhone),
    );
  }

  /// Builds a single OTP box - Professional design with centered cursor
  Widget _buildOtpBox(int index) {
    const double boxSize = 60.0;
    final bool isFocused = _otpFocusNodes[index].hasFocus;
    final bool hasValue = _otpValues[index].isNotEmpty;

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isFocused
                ? AppColor.buttonbackgroundcolor
                : hasValue
                ? AppColor.buttonbackgroundcolor.withValues(alpha: 0.4)
                : Colors.grey.shade300,
            width: isFocused ? 2.5 : 1.5,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: AppColor.buttonbackgroundcolor.withValues(
                      alpha: 0.25,
                    ),
                    blurRadius: 12,
                    spreadRadius: 0,
                    offset: const Offset(0, 4),
                  ),
                ]
              : hasValue
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 6,
                    spreadRadius: 0,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    spreadRadius: 0,
                    offset: const Offset(0, 1),
                  ),
                ],
        ),
        child: Center(
          child: TextFormField(
            controller: _otpControllers[index],
            focusNode: _otpFocusNodes[index],
            autofocus: index == 0,
            keyboardType: TextInputType.number,
            cursorColor: AppColor.buttonbackgroundcolor,
            cursorWidth: 2.5,
            cursorRadius: const Radius.circular(1),
            textAlign: TextAlign.center,
            textAlignVertical: TextAlignVertical.center,
            showCursor: true,
            style: AppTypography.headingLarge.withColor(Colors.black87),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              counterText: '',
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
              isDense: true,
            ),
            onChanged: (value) {
              if (value.length > 1) {
                if (value.trim().length > 1) {
                  _handlePaste(value, index);
                  return;
                }
              }

              if (value.isEmpty) {
                // Backspace pressed
                final bool wasEmptyBefore = _otpValues[index].isEmpty;
                _otpValues[index] = '';
                _otpControllers[index].text = ' ';
                _otpControllers[index].selection = TextSelection.fromPosition(
                  const TextPosition(offset: 1),
                );

                if (wasEmptyBefore && index > 0) {
                  _otpFocusNodes[index - 1].requestFocus();
                  _otpControllers[index - 1].text = ' ';
                  _otpValues[index - 1] = '';
                  _otpControllers[index - 1].selection =
                      TextSelection.fromPosition(const TextPosition(offset: 1));
                }

                // Trigger validation
                _formKey.currentState?.validate();
                setState(() {});
                return;
              }

              // Extract digit
              final digit = value.replaceAll(RegExp(r'[^0-9]'), '');
              if (digit.isNotEmpty) {
                final String singleDigit = digit.substring(digit.length - 1);
                _otpValues[index] = singleDigit;
                _otpControllers[index].text = singleDigit;
                _otpControllers[index].selection = TextSelection.fromPosition(
                  TextPosition(offset: singleDigit.length),
                );

                // Move to next box
                if (index < 3) {
                  _otpFocusNodes[index + 1].requestFocus();
                }
              } else {
                _otpControllers[index].text = ' ';
                _otpValues[index] = '';
                _otpControllers[index].selection = TextSelection.fromPosition(
                  const TextPosition(offset: 1),
                );
              }

              // Trigger validation
              _formKey.currentState?.validate();
              setState(() {});

              // Auto-verify if all 4 digits are entered
              if (_otpValues.every((val) => val.isNotEmpty) &&
                  _otpValues.join('').length == 4) {
                _handleVerifyOtp();
              }
            },
            onTap: () {
              if (_otpControllers[index].text == ' ') {
                _otpControllers[index].selection = TextSelection.fromPosition(
                  const TextPosition(offset: 1),
                );
              } else {
                _otpControllers[index].selection = TextSelection(
                  baseOffset: 0,
                  extentOffset: _otpControllers[index].text.length,
                );
              }
            },
          ),
        ),
      ),
    );
  }

  /// Handles paste operation
  void _handlePaste(String pastedValue, int startIndex) {
    String digitsOnly = pastedValue.replaceAll(RegExp(r'[^0-9]'), '');

    for (int i = 0; i < 4 && i < digitsOnly.length; i++) {
      int index = startIndex + i;
      if (index < 4) {
        _otpControllers[index].text = digitsOnly[i];
        _otpValues[index] = digitsOnly[i];
      }
    }

    // Focus next empty box or last box
    int nextIndex = (startIndex + digitsOnly.length).clamp(0, 3);
    _otpFocusNodes[nextIndex].requestFocus();

    // Auto-verify if all 4 digits are entered
    if (_otpValues.every((val) => val.isNotEmpty) &&
        _otpValues.join('').length == 4) {
      _handleVerifyOtp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginBloc, LoginState>(
      listenWhen: (previous, current) {
        if (current is LoginSuccess) {
          return previous is LoginLoading;
        }
        return true;
      },
      listener: (context, state) {
        // Handle state changes
        if (state is OtpSent) {
          // OTP resent successfully using standard AppSnackBar
          final target = _isEmail ? 'email' : 'WhatsApp';
          AppSnackBar.showSuccess(
            context,
            'OTP resent to your $target: $_formattedTarget',
          );
          if (_secondsRemaining == 0) {
            _startTimer(_nextTimerDuration);
          }
        } else if (state is LoginSuccess) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).clearSnackBars();

          // Update AuthBloc with logged in state
          if (state.token != null && state.token!.isNotEmpty) {
            context.read<AuthBloc>().add(AuthLoggedIn(state.token!));
          } else {
            // If token is null, try to get it from storage
            AuthStorage().getToken().then((token) {
              if (token != null && token.isNotEmpty && context.mounted) {
                context.read<AuthBloc>().add(AuthLoggedIn(token));
              }
            });
          }

          // Send FCM token to backend so push notifications can target this device
          PushNotificationService.instance.sendTokenToBackendIfLoggedIn();

          // Navigate to HomeScreen and remove all previous routes
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (context) => const MainLayoutScreen(),
            ),
            (Route<dynamic> route) => false,
          );
        } else if (state is LoginFailure) {
          // Show error message - check if it's explicitly about an incorrect code
          String errorMessage = state.message;
          if (errorMessage.toLowerCase().contains('incorrect') ||
              errorMessage.toLowerCase().contains('invalid code') ||
              errorMessage.toLowerCase().contains('wrong') ||
              errorMessage.toLowerCase().contains('does not match')) {
            errorMessage = 'The entered OTP is incorrect. Please try again';
          }

          // Show error message using standard AppSnackBar
          AppSnackBar.showError(context, errorMessage);

          // Clear OTP fields on error (reset to space placeholder)
          for (int i = 0; i < 4; i++) {
            _otpControllers[i].text = ' ';
            _otpValues[i] = '';
          }
          _otpFocusNodes[0].requestFocus();
        }
      },
      builder: (context, state) {
        // Determine loading state
        final isLoading = state is LoginLoading;

        return Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: true,
          body: SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 24,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // A small drag handle for the bottom sheet
                        Center(
                          child: Container(
                            width: 40,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(2.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Page step indicator dots
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Colors.grey,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                width: 16,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: AppColor.buttonbackgroundcolor,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Row: Back Button + Title
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                if (Navigator.of(context).canPop()) {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.chevron_left,
                                  color: AppColor.secondary,
                                  size: 24,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Enter OTP",
                                    style: AppTypography.title.copyWith(
                                      color: AppColor.secondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Sent to ${widget.emailOrPhone}",
                                    style: AppTypography.caption.copyWith(
                                      color: Colors.grey.shade600,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),

                        // Centered verification logo + details
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: _isEmail
                                      ? AppColor.secondary
                                      : const Color(0xFF25D366),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_isEmail
                                              ? AppColor.secondary
                                              : const Color(0xFF25D366))
                                          .withValues(alpha: 0.25),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    _isEmail
                                        ? Icons.email_outlined
                                        : Icons.chat_bubble_outline_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _isEmail
                                    ? "Check your Email"
                                    : "Check your WhatsApp",
                                style: AppTypography.title.copyWith(
                                  color: AppColor.secondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  _isEmail
                                      ? "Enter the 4-digit code sent to\n$_formattedTarget"
                                      : "Enter the 4-digit code sent to your WhatsApp\n$_formattedTarget",
                                  textAlign: TextAlign.center,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: Colors.grey.shade600,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // OTP Inputs
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(4, (index) {
                            return Padding(
                              padding: EdgeInsets.only(
                                right: index < 3 ? 16 : 0,
                              ),
                              child: _buildOtpBox(index),
                            );
                          }),
                        ),
                        const SizedBox(height: 8),

                        // Error text if any
                        Builder(
                          builder: (context) {
                            final otpError = _validateOtp();
                            if (otpError != null &&
                                _otpValues.any((v) => v.isNotEmpty)) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Center(
                                  child: Text(
                                    otpError,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.caption.medium
                                        .withColor(Colors.red.shade600),
                                  ),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                        const SizedBox(height: 24),

                        // Resend Timer Countdown or link
                        Center(
                          child: _secondsRemaining > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.timer_outlined,
                                        size: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Resend in ${_formatDuration(_secondsRemaining)}",
                                        style: AppTypography.bodySmall.medium
                                            .copyWith(
                                              color: Colors.grey.shade700,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                )
                              : TextButton.icon(
                                  onPressed: isLoading
                                      ? null
                                      : _handleResendOtp,
                                  icon: Icon(
                                    Icons.refresh_rounded,
                                    size: 16,
                                    color: AppColor.buttonbackgroundcolor,
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  label: Text(
                                    _isEmail
                                        ? "Resend OTP via Email"
                                        : "Resend OTP via WhatsApp",
                                    style: AppTypography.bodySmall.bold
                                        .copyWith(
                                          color: AppColor.buttonbackgroundcolor,
                                          decoration: TextDecoration.underline,
                                          decorationColor:
                                              AppColor.buttonbackgroundcolor,
                                        ),
                                  ),
                                ),
                        ),
                        const SizedBox(height: 24),

                        // Styled Verification Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColor.buttonbackgroundcolor,
                              foregroundColor: Colors.white,
                              elevation: isLoading ? 0 : 2,
                              shadowColor: AppColor.buttonbackgroundcolor
                                  .withValues(alpha: 0.3),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onPressed: isLoading ? null : _handleVerifyOtp,
                            child: isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : Text(
                                    "Verify OTP",
                                    style: AppTypography.button,
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Change phone/email link (goes back)
                        Center(
                          child: TextButton.icon(
                            onPressed: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              }
                            },
                            icon: Icon(
                              Icons.arrow_back,
                              size: 16,
                              color: Colors.grey.shade600,
                            ),
                            label: Text(
                              _isEmail
                                  ? "Change email"
                                  : "Change WhatsApp number",
                              style: AppTypography.bodySmall.medium.copyWith(
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const AuthTermsConditionsWidget(),
                      ],
                    ),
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
