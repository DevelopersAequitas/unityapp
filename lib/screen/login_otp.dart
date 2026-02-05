import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/theme/color/app_color.dart';

class LoginOtpScreen extends StatefulWidget {
  const LoginOtpScreen({super.key});

  @override
  State<LoginOtpScreen> createState() => _LoginOtpScreenState();
}

class _LoginOtpScreenState extends State<LoginOtpScreen> {
  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  // Focus Nodes
  final _phoneFocus = FocusNode();
  final _otpFocus = FocusNode();

  // State
  bool _otpSent = false;
  bool _isVerifying = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _phoneFocus.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  // Adaptive breakpoints
  bool _isSmallPhone(double width) => width < 360;
  bool _isPhone(double width) => width >= 360 && width < 600;
  bool _isTablet(double width) => width >= 600 && width < 900;
  bool _isDesktop(double width) => width >= 900;
  bool _isLandscape(double width, double height) => width > height;

  void _handleSendOtp() {
    if (_formKey.currentState!.validate()) {
      if (_phoneController.text.isNotEmpty) {
        setState(() {
          _otpSent = true;
        });
        _otpFocus.requestFocus();
      }
    }
  }

  void _handleVerify() {
    if (_otpController.text.length == 6) {
      setState(() {
        _isVerifying = true;
      });
      // Handle verification logic here
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          setState(() {
            _isVerifying = false;
          });
          // Navigate to next screen on success
        }
      });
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
    final bool isPhone = _isPhone(w);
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
        toolbarHeight: isLandscape && !isDesktop ? 48 : null,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: isTablet || isDesktop ? 22 : 20,
          ),
          color: AppColor.headingtext,
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const WelcomeScreen(),
              ),
            );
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
                contentWidth = isLandscape ? 600 : 500;
              } else if (isTablet) {
                contentWidth = isLandscape
                    ? constraints.maxWidth * 0.85
                    : constraints.maxWidth * 0.75;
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
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo
                        _buildLogo(h, isTablet, isDesktop, isSmallPhone),
                        SizedBox(height: getAdaptiveSpacing(h * 0.03)),

                        // Header Section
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

                        // Phone Number Section
                        _buildPhoneSection(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isLandscape,
                          isSmallPhone,
                          textScaleFactor,
                          getAdaptiveSpacing,
                        ),

                        SizedBox(height: getAdaptiveSpacing(h * 0.03)),

                        // Divider
                        _buildDivider(w, isTablet, isDesktop, isSmallPhone, textScaleFactor),

                        SizedBox(height: getAdaptiveSpacing(h * 0.03)),

                        // OTP Section
                        _buildOtpSection(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isLandscape,
                          isSmallPhone,
                          textScaleFactor,
                          getAdaptiveSpacing,
                        ),

                        SizedBox(height: getAdaptiveSpacing(h * 0.04)),

                        // Terms of Service
                        _buildTermsText(w, isTablet, isDesktop, isSmallPhone, textScaleFactor),

                        SizedBox(height: getAdaptiveSpacing(h * 0.02)),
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

  Widget _buildLogo(double h, bool isTablet, bool isDesktop, bool isSmallPhone) {
    double logoSize = isDesktop
        ? 120
        : (isTablet
            ? 100
            : (isSmallPhone ? h * 0.12 : h * 0.15));

    return Container(
      constraints: BoxConstraints(
        maxHeight: logoSize,
        maxWidth: logoSize * 1.2, // Allow for wider logos
      ),
      padding: const EdgeInsets.all(8),
      alignment: Alignment.center,
      child: Image.asset(
        AppAssets.peersGlobalLogo,
        fit: BoxFit.contain,
        alignment: Alignment.center,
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
    double getTitleFontSize() {
      if (isDesktop) return isLandscape ? 38 : 40;
      if (isTablet) return isLandscape ? 32 : 36;
      if (isSmallPhone) return w * 0.062;
      return w * 0.07;
    }

    double getSubtitleFontSize() {
      if (isDesktop) return 17;
      if (isTablet) return isLandscape ? 15 : 16;
      if (isSmallPhone) return w * 0.034;
      return w * 0.038;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          "Welcome to Unity",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: getTitleFontSize() * textScaleFactor,
            fontWeight: FontWeight.w700,
            color: AppColor.headingtext,
            letterSpacing: -0.5,
            height: 1.2,
          ),
        ),
        SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.01),
        Text(
          "Login to connect with your community",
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

  Widget _buildPhoneSection(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
    double Function(double) getAdaptiveSpacing,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Phone Number Label
        _buildFieldLabel("Phone Number", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.008),
        // Phone Input Field
        _buildPhoneField(
          w,
          isTablet,
          isDesktop,
          isSmallPhone,
          textScaleFactor,
        ),
        SizedBox(height: getAdaptiveSpacing(h * 0.025)),
        // Send OTP Button
        _buildSendOtpButton(
          w,
          h,
          isTablet,
          isDesktop,
          isLandscape,
          isSmallPhone,
          textScaleFactor,
        ),
      ],
    );
  }

  Widget _buildOtpSection(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
    double Function(double) getAdaptiveSpacing,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // OTP Label
        _buildFieldLabel(
          "One-Time Password (OTP)",
          w,
          isTablet,
          isDesktop,
          isSmallPhone,
          textScaleFactor,
        ),
        SizedBox(height: isLandscape && !isDesktop ? h * 0.005 : h * 0.008),
        // OTP Input Field
        _buildOtpField(
          w,
          isTablet,
          isDesktop,
          isSmallPhone,
          textScaleFactor,
        ),
        SizedBox(height: getAdaptiveSpacing(h * 0.025)),
        // Verify Button
        _buildVerifyButton(
          w,
          h,
          isTablet,
          isDesktop,
          isLandscape,
          isSmallPhone,
          textScaleFactor,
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

    return Text(
      text,
      style: TextStyle(
        fontSize: getLabelFontSize() * textScaleFactor,
        fontWeight: FontWeight.w600,
        color: AppColor.headingtext,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildPhoneField(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getFieldFontSize() {
      if (isDesktop) return 17;
      if (isTablet) return 16;
      if (isSmallPhone) return w * 0.038;
      return w * 0.042;
    }

    double getIconSize() {
      if (isDesktop) return 24;
      if (isTablet) return 22;
      return 20;
    }

    double getHorizontalPadding() {
      if (isDesktop) return 22;
      if (isTablet) return 20;
      if (isSmallPhone) return 14;
      return 16;
    }

    double getVerticalPadding() {
      if (isDesktop) return 22;
      if (isTablet) return 20;
      if (isSmallPhone) return 16;
      return 18;
    }

    double getBorderRadius() {
      if (isDesktop || isTablet) return 14;
      return 12;
    }

    return TextFormField(
      controller: _phoneController,
      focusNode: _phoneFocus,
      keyboardType: TextInputType.phone,
      enabled: !_otpSent,
      style: TextStyle(
        fontSize: getFieldFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: AppColor.headingtext,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Phone number is required';
        }
        final trimmedValue = value.trim().replaceAll(RegExp(r'[^0-9]'), '');
        if (trimmedValue.length != 10) {
          return 'Mobile number must be exactly 10 digits';
        }
        if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmedValue)) {
          return 'Please enter a valid 10-digit mobile number';
        }
        return null;
      },
      decoration: InputDecoration(
        prefixIcon: Icon(
          Icons.phone_outlined,
          color: Colors.grey.shade600,
          size: getIconSize(),
        ),
        hintText: "Enter Your Phone Number",
        hintStyle: TextStyle(
          color: Colors.grey.shade400,
          fontSize: getFieldFontSize() * textScaleFactor,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: EdgeInsets.symmetric(
          horizontal: getHorizontalPadding(),
          vertical: getVerticalPadding(),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(
            color: AppColor.buttonbackgroundcolor,
            width: 2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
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
    double getFieldFontSize() {
      if (isDesktop) return 17;
      if (isTablet) return 16;
      if (isSmallPhone) return w * 0.038;
      return w * 0.042;
    }

    double getIconSize() {
      if (isDesktop) return 24;
      if (isTablet) return 22;
      return 20;
    }

    double getHorizontalPadding() {
      if (isDesktop) return 22;
      if (isTablet) return 20;
      if (isSmallPhone) return 14;
      return 16;
    }

    double getVerticalPadding() {
      if (isDesktop) return 22;
      if (isTablet) return 20;
      if (isSmallPhone) return 16;
      return 18;
    }

    double getBorderRadius() {
      if (isDesktop || isTablet) return 14;
      return 12;
    }

    return TextFormField(
      controller: _otpController,
      focusNode: _otpFocus,
      keyboardType: TextInputType.number,
      maxLength: 6,
      enabled: _otpSent,
      obscureText: false,
      style: TextStyle(
        fontSize: getFieldFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: AppColor.headingtext,
      ),
      onChanged: (value) {
        setState(() {}); // Update button state
      },
      decoration: InputDecoration(
        prefixIcon: Icon(
          Icons.lock_outline,
          color: Colors.grey.shade600,
          size: getIconSize(),
        ),
        hintText: "Enter 6-Digit Code",
        hintStyle: TextStyle(
          color: Colors.grey.shade400,
          fontSize: getFieldFontSize() * textScaleFactor,
          fontWeight: FontWeight.w400,
        ),
        counterText: "",
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: EdgeInsets.symmetric(
          horizontal: getHorizontalPadding(),
          vertical: getVerticalPadding(),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(
            color: AppColor.buttonbackgroundcolor,
            width: 2,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
      ),
    );
  }

  Widget _buildDivider(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getDividerFontSize() {
      if (isDesktop) return 14;
      if (isTablet) return 13;
      if (isSmallPhone) return w * 0.03;
      return w * 0.032;
    }

    return Row(
      children: [
        Expanded(
          child: Divider(
            color: Colors.grey.shade300,
            thickness: 1,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Text(
            "Enter OTP below",
            style: TextStyle(
              fontSize: getDividerFontSize() * textScaleFactor,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Colors.grey.shade300,
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _buildSendOtpButton(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getButtonHeight() {
      if (isDesktop) return 58;
      if (isTablet) return isLandscape ? 52 : 56;
      if (isSmallPhone) return h * 0.058;
      return h * 0.065;
    }

    double getButtonFontSize() {
      if (isDesktop) return 19;
      if (isTablet) return 18;
      if (isSmallPhone) return w * 0.044;
      return w * 0.048;
    }

    double getBorderRadius() {
      if (isDesktop || isTablet) return 14;
      return 12;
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
            borderRadius: BorderRadius.circular(getBorderRadius()),
          ),
        ),
        onPressed: _otpSent ? null : _handleSendOtp,
        child: Text(
          "Send OTP",
          style: TextStyle(
            fontSize: getButtonFontSize() * textScaleFactor,
            fontWeight: FontWeight.w600,
            color: AppColor.white,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }

  Widget _buildVerifyButton(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getButtonHeight() {
      if (isDesktop) return 58;
      if (isTablet) return isLandscape ? 52 : 56;
      if (isSmallPhone) return h * 0.058;
      return h * 0.065;
    }

    double getButtonFontSize() {
      if (isDesktop) return 19;
      if (isTablet) return 18;
      if (isSmallPhone) return w * 0.044;
      return w * 0.048;
    }

    double getBorderRadius() {
      if (isDesktop || isTablet) return 14;
      return 12;
    }

    bool isEnabled = _otpSent && _otpController.text.length == 6 && !_isVerifying;

    return SizedBox(
      width: double.infinity,
      height: getButtonHeight(),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isEnabled
              ? Colors.grey.shade200
              : Colors.grey.shade100,
          elevation: isEnabled ? 1 : 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(getBorderRadius()),
          ),
        ),
        onPressed: isEnabled ? _handleVerify : null,
        child: _isVerifying
            ? SizedBox(
                height: getButtonFontSize(),
                width: getButtonFontSize(),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColor.headingtext),
                ),
              )
            : Text(
                "Verify",
                style: TextStyle(
                  fontSize: getButtonFontSize() * textScaleFactor,
                  fontWeight: FontWeight.w600,
                  color: AppColor.headingtext,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  Widget _buildTermsText(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getTermsFontSize() {
      if (isDesktop) return 13;
      if (isTablet) return 12;
      if (isSmallPhone) return w * 0.028;
      return w * 0.03;
    }

    return Text(
      "By continuing, you agree to our Terms of Service.",
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: getTermsFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: Colors.grey.shade500,
        height: 1.4,
      ),
    );
  }
}

