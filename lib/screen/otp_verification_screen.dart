import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;

  const OtpVerificationScreen({super.key, required this.email});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  // Form Key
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

  // State & Timer
  bool _isVerifying = false;
  Timer? _timer;
  int _secondsRemaining = 30;
  int _resendAttempts = 0;

  String _formatDuration(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes > 0) {
      return '$minutes:${seconds.toString().padLeft(2, '0')}';
    }
    return '${seconds}s';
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
    _startTimer();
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

  // Validate OTP
  String? _validateOtp() {
    String otp = _otpValues.join('');
    if (otp.length != 4) {
      return 'Please enter complete OTP';
    }
    return null;
  }

  String get _completeOtp => _otpValues.join('');

  Future<void> _handleVerifyOTP() async {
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

    setState(() {
      _isVerifying = true;
    });

    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    try {
      // Simulate/Handle Verification
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        setState(() {
          _isVerifying = false;
        });

        debugPrint('Verifying OTP: $_completeOtp');

        // Navigate to reset password screen when active
        // Navigator.pushReplacement(
        //   context,
        //   MaterialPageRoute(
        //     builder: (context) => ResetPasswordScreen(
        //       email: widget.email,
        //       otp: _completeOtp,
        //     ),
        //   ),
        // );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('OTP Verified successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('An error occurred. Please try again.'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleResendOtp() {
    if (_secondsRemaining > 0) return;
    
    // Clear all OTP fields (reset to space placeholder)
    for (int i = 0; i < 4; i++) {
      _otpControllers[i].text = ' ';
      _otpValues[i] = '';
    }
    // Focus first box
    _otpFocusNodes[0].requestFocus();

    _resendAttempts++;
    _startTimer(_resendAttempts >= 1 ? 60 : 30);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('OTP resent successfully!'),
        backgroundColor: AppColor.buttonbackgroundcolor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Builds a single OTP box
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
                _handleVerifyOTP();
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
      _handleVerifyOTP();
    }
  }

  @override
  Widget build(BuildContext context) {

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
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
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
                                        "Sent to ${widget.email}",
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

                            // Centered mail verification logo + details
                            Center(
                              child: Column(
                                children: [
                                  Container(
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      color: AppColor.secondary,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.mail_outline,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    "Check your email",
                                    style: AppTypography.title.copyWith(
                                      color: AppColor.secondary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Enter the 4-digit code we sent to verify your identity",
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: Colors.grey.shade500,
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
                                            style: AppTypography.bodySmall.medium.copyWith(
                                              color: Colors.grey.shade700,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : TextButton.icon(
                                      onPressed: _handleResendOtp,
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
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      label: Text(
                                        "Resend OTP",
                                        style: AppTypography.bodySmall.bold.copyWith(
                                          color: AppColor.buttonbackgroundcolor,
                                          decoration: TextDecoration.underline,
                                          decorationColor: AppColor.buttonbackgroundcolor,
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
                                  elevation: _isVerifying ? 0 : 2,
                                  shadowColor: AppColor.buttonbackgroundcolor
                                      .withValues(alpha: 0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                ),
                                onPressed: _isVerifying ? null : _handleVerifyOTP,
                                child: _isVerifying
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

                            // Change email link (goes back)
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
                                  "Change email",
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
          }
        }
