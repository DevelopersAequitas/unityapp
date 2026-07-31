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

import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';

/// LoginOtpVerificationScreen - Modern OTP verification screen for login
///
/// This screen is shown after user requests OTP for login.
/// User enters 4-digit OTP to complete the login process.
class LoginOtpVerificationScreen extends StatefulWidget {
  final String email;

  const LoginOtpVerificationScreen({super.key, required this.email});

  @override
  State<LoginOtpVerificationScreen> createState() =>
      _LoginOtpVerificationScreenState();
}

class _LoginOtpVerificationScreenState
    extends State<LoginOtpVerificationScreen> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // OTP Controllers for 4 boxes
  final List<TextEditingController> _otpControllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  // Focus Nodes for 4 boxes
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  // Track OTP values
  final List<String> _otpValues = ['', '', '', ''];

  @override
  void initState() {
    super.initState();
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
        email: widget.email,
        otp: _completeOtp,
        deviceName: deviceName,
      ),
    );
  }

  /// Handles resend OTP
  void _handleResendOtp() {
    // Clear all OTP fields (reset to space placeholder)
    for (int i = 0; i < 4; i++) {
      _otpControllers[i].text = ' ';
      _otpValues[i] = '';
    }
    // Focus first box
    _otpFocusNodes[0].requestFocus();
    // Dispatch OtpRequested event to resend OTP
    context.read<LoginBloc>().add(OtpRequested(email: widget.email));
  }

  /// Builds a single OTP box - Professional design with centered cursor
  Widget _buildOtpBox(int index) {
    // Compact size for better UX
    const double boxSize = 52.0;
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
                  _otpControllers[index - 1].selection = TextSelection.fromPosition(
                    const TextPosition(offset: 1),
                  );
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
              if (_otpValues.every((val) => val.isNotEmpty) && _otpValues.join('').length == 4) {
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
    if (_otpValues.every((val) => val.isNotEmpty) && _otpValues.join('').length == 4) {
      _handleVerifyOtp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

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
          // OTP resent successfully
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 12),
                  Expanded(child: Text('OTP resent to ${widget.email}')),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.all(16),
            ),
          );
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
          // Show error message - check if it's OTP related
          String errorMessage = state.message;
          if (errorMessage.toLowerCase().contains('otp') ||
              errorMessage.toLowerCase().contains('incorrect')) {
            errorMessage = 'The entered OTP is incorrect. Please try again';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(errorMessage)),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              margin: const EdgeInsets.all(16),
            ),
          );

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
          backgroundColor: Colors.white,
          extendBodyBehindAppBar: false,
          appBar: SharedAppBar(backgroundColor: Colors.white, elevation: 0),
          body: SafeArea(
            top: true,
            bottom: true,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.06,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              SizedBox(height: 20),

                              // Main Heading - Centered
                              Text(
                                "Verify OTP",
                                textAlign: TextAlign.center,
                                style: AppTypography.headingLarge.withColor(
                                  Colors.grey.shade900,
                                ),
                              ),

                              SizedBox(height: 16),

                              // Subtitle - Centered
                              Text(
                                "We've sent a verification code to",
                                textAlign: TextAlign.center,
                                style: AppTypography.body.withColor(
                                  Colors.grey.shade600,
                                ),
                              ),

                              SizedBox(height: 8),

                              // Email - Centered
                              Text(
                                widget.email,
                                textAlign: TextAlign.center,
                                style: AppTypography.body.semiBold.withColor(
                                  AppColor.buttonbackgroundcolor,
                                ),
                              ),

                              SizedBox(height: 48),

                              // OTP Boxes Row - Centered, Professional spacing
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

                              SizedBox(height: 8),

                              // Validation error (if any) - Centered
                              Builder(
                                builder: (context) {
                                  final otpError = _validateOtp();
                                  if (otpError != null &&
                                      _otpValues.any((v) => v.isNotEmpty)) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Text(
                                        otpError,
                                        textAlign: TextAlign.center,
                                        style: AppTypography.caption.medium
                                            .withColor(Colors.red.shade600),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),

                              SizedBox(height: 32),

                              // Resend OTP Link - Centered
                              Center(
                                child: TextButton(
                                  onPressed: isLoading
                                      ? null
                                      : _handleResendOtp,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    "Resend OTP",
                                    style: AppTypography
                                        .body
                                        .semiBold
                                        .underlined
                                        .withColor(
                                          isLoading
                                              ? Colors.grey.shade400
                                              : AppColor.buttonbackgroundcolor,
                                        ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 32),

                              // Verify OTP Button - Professional design
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        AppColor.buttonbackgroundcolor,
                                    foregroundColor: Colors.white,
                                    elevation: isLoading ? 0 : 2,
                                    shadowColor: AppColor.buttonbackgroundcolor
                                        .withValues(alpha: 0.3),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  onPressed: isLoading
                                      ? null
                                      : _handleVerifyOtp,
                                  child: isLoading
                                      ? const SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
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

                                SizedBox(
                                  height:
                                      MediaQuery.of(context).viewInsets.bottom > 0
                                      ? 20
                                      : 20,
                                ),
                                const AuthTermsConditionsWidget(),
                              ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
