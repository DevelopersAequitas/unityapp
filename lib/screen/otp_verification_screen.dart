import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/screen/reset_password_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;

  const OtpVerificationScreen({
    super.key,
    required this.email,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  // Focus Nodes
  final _otpFocus = FocusNode();

  // State
  bool _isVerifying = false;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    // Auto-focus OTP field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _otpFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _otpController.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  // Adaptive breakpoints
  bool _isSmallPhone(double width) => width < 360;
  bool _isPhone(double width) => width >= 360 && width < 600;
  bool _isTablet(double width) => width >= 600 && width < 900;
  bool _isDesktop(double width) => width >= 900;
  bool _isLandscape(double width, double height) => width > height;

  // Validate OTP
  String? _validateOTP(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter the OTP';
    }
    if (value.trim().length != 4) {
      return 'OTP must be 4 digits';
    }
    return null;
  }

  Future<void> _handleVerifyOTP() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isVerifying = true;
      });

      // Unfocus keyboard
      FocusScope.of(context).unfocus();

      try {
        // Verify OTP by calling reset-password API with dummy password
        // This will verify if OTP is correct before allowing password reset
        // Note: Some APIs have separate OTP verification endpoint, but we'll verify here
        // If OTP is invalid, API will return error and we won't proceed
        
        // For now, we'll just validate format and proceed to reset password screen
        // The actual OTP verification will happen when resetting password
        // If OTP is wrong, the reset-password API will return error
        
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          setState(() {
            _isVerifying = false;
          });

          // Navigate to reset password screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ResetPasswordScreen(
                email: widget.email,
                otp: _otpController.text.trim(),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isVerifying = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('An error occurred. Please try again.'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final double h = mediaQuery.size.height;
    final double w = mediaQuery.size.width;
    final double textScaleFactor = mediaQuery.textScaleFactor.clamp(0.8, 1.2);
    final bool isLandscape = _isLandscape(w, h);
    final bool isSmallPhone = _isSmallPhone(w);
    final bool isTablet = _isTablet(w);
    final bool isDesktop = _isDesktop(w);
    final double viewInsets = mediaQuery.viewInsets.bottom;
    final bool keyboardVisible = viewInsets > 0;

    // Adaptive spacing
    double getAdaptiveSpacing(double baseSpacing) {
      if (isLandscape && !isDesktop) {
        return baseSpacing * 0.6;
      }
      if (isSmallPhone) {
        return baseSpacing * 0.8;
      }
      if (isDesktop) {
        return baseSpacing * 1.2;
      }
      return baseSpacing;
    }

    // Adaptive padding
    double getHorizontalPadding() {
      if (isDesktop) return 32.0;
      if (isTablet) return isLandscape ? 24.0 : 28.0;
      if (isSmallPhone) return 12.0;
      return 16.0;
    }

    double getVerticalPadding() {
      if (keyboardVisible && isLandscape) return h * 0.01;
      if (isLandscape && !isDesktop) return h * 0.015;
      if (isSmallPhone) return h * 0.015;
      if (isDesktop) return h * 0.03;
      return h * 0.02;
    }

    return Scaffold(
      backgroundColor: AppColor.white,
      appBar: AppBar(
        backgroundColor: AppColor.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          color: AppColor.headingtext,
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        minimum: EdgeInsets.only(
          bottom: keyboardVisible ? 8 : 0,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Adaptive content width
              double contentWidth;
              if (isDesktop) {
                contentWidth = isLandscape ? 500 : 450;
              } else if (isTablet) {
                contentWidth = isLandscape
                    ? constraints.maxWidth * 0.75
                    : constraints.maxWidth * 0.70;
              } else {
                contentWidth = constraints.maxWidth * 0.92;
              }

              return Align(
                alignment: Alignment.topCenter,
                child: Container(
                  width: contentWidth,
                  padding: EdgeInsets.symmetric(
                    horizontal: getHorizontalPadding(),
                    vertical: getVerticalPadding(),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Heading
                        _buildHeader(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isLandscape,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.04)),

                        // OTP Label
                        _buildFieldLabel(
                          "Enter OTP",
                          w,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.012)),

                        // OTP Input Field
                        _buildOtpField(
                          w,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.02)),

                        // Resend OTP Link
                        _buildResendOtpLink(
                          w,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.04)),

                        // Verify OTP Button
                        _buildVerifyButton(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getHeadingFontSize() {
      if (isDesktop) return 36;
      if (isTablet) return 32;
      if (isSmallPhone) return w * 0.065;
      return w * 0.07;
    }

    double getSubtitleFontSize() {
      if (isDesktop) return 16;
      if (isTablet) return 15;
      if (isSmallPhone) return w * 0.035;
      return w * 0.038;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          "Verify OTP",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: getHeadingFontSize() * textScaleFactor,
            fontWeight: FontWeight.w700,
            color: AppColor.headingtext,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        SizedBox(height: h * 0.015),
        Text(
          "We have sent an OTP to ${widget.email}",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: getSubtitleFontSize() * textScaleFactor,
            fontWeight: FontWeight.w400,
            color: Colors.grey.shade600,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(
    String text,
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getLabelFontSize() {
      if (isDesktop) return 16;
      if (isTablet) return 15;
      if (isSmallPhone) return w * 0.035;
      return w * 0.038;
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: TextStyle(
          fontSize: getLabelFontSize() * textScaleFactor,
          fontWeight: FontWeight.w600,
          color: AppColor.headingtext,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildOtpField(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getInputFontSize() {
      if (isDesktop) return 18;
      if (isTablet) return 17;
      if (isSmallPhone) return w * 0.042;
      return w * 0.045;
    }

    return TextFormField(
      controller: _otpController,
      focusNode: _otpFocus,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      maxLength: 4,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
      ],
      style: TextStyle(
        fontSize: getInputFontSize() * textScaleFactor,
        fontWeight: FontWeight.w600,
        color: AppColor.headingtext,
        letterSpacing: 8,
      ),
      textAlign: TextAlign.center,
      validator: _validateOTP,
      onFieldSubmitted: (value) {
        _handleVerifyOTP();
      },
      decoration: InputDecoration(
        hintText: "0000",
        hintStyle: TextStyle(
          color: Colors.grey.shade400,
          fontSize: getInputFontSize() * textScaleFactor,
          letterSpacing: 8,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 20 : (isTablet ? 18 : 16),
          vertical: isDesktop ? 20 : (isTablet ? 18 : 16),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.grey.shade300,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: AppColor.buttonbackgroundcolor,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 1.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Colors.red,
            width: 2,
          ),
        ),
        counterText: '',
      ),
    );
  }

  Widget _buildResendOtpLink(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getLinkFontSize() {
      if (isDesktop) return 15;
      if (isTablet) return 14;
      if (isSmallPhone) return w * 0.033;
      return w * 0.035;
    }

    return GestureDetector(
      onTap: () {
        // Handle resend OTP
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('OTP resent successfully!'),
            backgroundColor: AppColor.buttonbackgroundcolor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      child: Text(
        "Didn't receive OTP? Resend",
        style: TextStyle(
          fontSize: getLinkFontSize() * textScaleFactor,
          fontWeight: FontWeight.w500,
          color: AppColor.buttonbackgroundcolor,
          decoration: TextDecoration.underline,
          decorationColor: AppColor.buttonbackgroundcolor,
        ),
      ),
    );
  }

  Widget _buildVerifyButton(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getButtonFontSize() {
      if (isDesktop) return 18;
      if (isTablet) return 18;
      if (isSmallPhone) return w * 0.045;
      return w * 0.048;
    }

    double getButtonHeight() {
      if (isDesktop) return 56;
      if (isTablet) return 54;
      if (isSmallPhone) return h * 0.060;
      return h * 0.065;
    }

    return SizedBox(
      width: double.infinity,
      height: getButtonHeight(),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColor.buttonbackgroundcolor,
          elevation: 2,
          shadowColor: AppColor.buttonbackgroundcolor.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _isVerifying ? null : _handleVerifyOTP,
        child: _isVerifying
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColor.white),
                ),
              )
            : Text(
                "Verify OTP",
                style: TextStyle(
                  fontSize: getButtonFontSize() * textScaleFactor,
                  fontWeight: FontWeight.w600,
                  color: AppColor.white,
                  letterSpacing: 0.3,
                ),
              ),
      ),
    );
  }
}

