import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/screen/otp_verification_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/theme/color/app_color.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  // Focus Nodes
  final _emailFocus = FocusNode();

  // State
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _emailController.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  // Adaptive breakpoints
  bool _isSmallPhone(double width) => width < 360;
  bool _isPhone(double width) => width >= 360 && width < 600;
  bool _isTablet(double width) => width >= 600 && width < 900;
  bool _isDesktop(double width) => width >= 900;
  bool _isLandscape(double width, double height) => width > height;

  // Validate email
  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address';
    }
    final trimmedValue = value.trim();
    // Basic email validation
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    
    if (!emailRegex.hasMatch(trimmedValue)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  Future<void> _handleSendOTP() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      
      // Unfocus keyboard
      FocusScope.of(context).unfocus();
      
      try {
        // Call forgot password API
        final response = await _apiService.post(
          '/auth/forgot-password',
          body: {
            'email': _emailController.text.trim(),
          },
          requiresAuth: false,
        );
        
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          if (response.statusCode == 200) {
            // Email found - show professional alert for 4 seconds
            _showSuccessAlert();
          } else if (response.statusCode == 422) {
            // Email not found or invalid
            final errorMessage = _apiService.extractErrorMessage(response);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage.isNotEmpty 
                    ? errorMessage 
                    : 'Email not found. Please check and try again.'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else {
            // Other error
            final errorMessage = _apiService.extractErrorMessage(response);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage.isNotEmpty 
                    ? errorMessage 
                    : 'An error occurred. Please try again.'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Network error. Please check your connection.'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _showSuccessAlert() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return _SuccessAlertDialog(
          email: _emailController.text.trim(),
          onClose: () {
            Navigator.of(context).pop(); // Close alert
            // Navigate to OTP verification screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => OtpVerificationScreen(
                  email: _emailController.text.trim(),
                ),
              ),
            );
          },
        );
      },
    );
    
    // Auto-close after 4 seconds
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(); // Close alert
        // Navigate to OTP verification screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => OtpVerificationScreen(
              email: _emailController.text.trim(),
            ),
          ),
        );
      }
    });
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

                        // Email Label
                        _buildFieldLabel(
                          "Email",
                          w,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.012)),

                        // Email Input Field
                        _buildCustomField(
                          controller: _emailController,
                          focusNode: _emailFocus,
                          hint: "example@email.com",
                          keyboardType: TextInputType.emailAddress,
                          w: w,
                          isTablet: isTablet,
                          isDesktop: isDesktop,
                          isSmallPhone: isSmallPhone,
                          textScaleFactor: textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.04)),

                        // Send OTP Button
                        _buildSendOTPButton(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isSmallPhone,
                          textScaleFactor,
                        ),
                        SizedBox(height: getAdaptiveSpacing(h * 0.03)),

                        // Back to Login Link
                        _buildBackToLoginLink(
                          w,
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
          "Forgot Password?",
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
          "Enter your email address and we will send you an OTP.",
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

  Widget _buildCustomField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hint,
    required double w,
    required bool isTablet,
    required bool isDesktop,
    required bool isSmallPhone,
    required double textScaleFactor,
    TextInputType keyboardType = TextInputType.text,
  }) {
    double getInputFontSize() {
      if (isDesktop) return 16;
      if (isTablet) return 16;
      if (isSmallPhone) return w * 0.040;
      return w * 0.042;
    }

    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.done,
      style: TextStyle(
        fontSize: getInputFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: AppColor.headingtext,
      ),
      validator: _validateEmail,
      onFieldSubmitted: (value) {
        focusNode.unfocus();
        _handleSendOTP();
      },
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          color: Colors.grey.shade500,
          fontSize: getInputFontSize() * textScaleFactor,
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
      ),
    );
  }

  Widget _buildSendOTPButton(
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
        onPressed: _isLoading ? null : _handleSendOTP,
        child: _isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColor.white),
                ),
              )
            : Text(
                "Send OTP",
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

  Widget _buildBackToLoginLink(
    double w,
    bool isTablet,
    bool isDesktop,
    bool isSmallPhone,
    double textScaleFactor,
  ) {
    double getLinkFontSize() {
      if (isDesktop) return 16;
      if (isTablet) return 15;
      if (isSmallPhone) return w * 0.035;
      return w * 0.038;
    }

    return GestureDetector(
      onTap: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          ),
        );
      },
      child: Text(
        "Back to Login",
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
}

/// Professional and trendy success alert dialog
class _SuccessAlertDialog extends StatelessWidget {
  final String email;
  final VoidCallback onClose;

  const _SuccessAlertDialog({
    required this.email,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final double w = MediaQuery.of(context).size.width;
    final bool isSmallPhone = w < 360;
    final bool isTablet = w >= 600 && w < 900;
    final bool isDesktop = w >= 900;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: EdgeInsets.all(isDesktop ? 32 : (isTablet ? 28 : 24)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Success Icon with gradient background
            Container(
              width: isDesktop ? 80 : (isTablet ? 70 : 60),
              height: isDesktop ? 80 : (isTablet ? 70 : 60),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColor.buttonbackgroundcolor,
                    AppColor.buttonbackgroundcolor.withOpacity(0.8),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(
                Icons.check_circle,
                color: Colors.white,
                size: isDesktop ? 45 : (isTablet ? 40 : 35),
              ),
            ),
            SizedBox(height: isDesktop ? 24 : (isTablet ? 20 : 18)),
            
            // Title
            Text(
              'OTP Sent Successfully!',
              style: TextStyle(
                fontSize: isDesktop ? 24 : (isTablet ? 22 : 20),
                fontWeight: FontWeight.w700,
                color: AppColor.headingtext,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isDesktop ? 16 : (isTablet ? 14 : 12)),
            
            // Message
            Text(
              'Your OTP is sent in email\nplease check',
              style: TextStyle(
                fontSize: isDesktop ? 16 : (isTablet ? 15 : 14),
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade700,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isDesktop ? 8 : 6),
            
            // Email display
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 16 : (isTablet ? 14 : 12),
                vertical: isDesktop ? 10 : (isTablet ? 9 : 8),
              ),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.email_outlined,
                    size: isDesktop ? 18 : (isTablet ? 17 : 16),
                    color: AppColor.buttonbackgroundcolor,
                  ),
                  SizedBox(width: isDesktop ? 10 : 8),
                  Flexible(
                    child: Text(
                      email,
                      style: TextStyle(
                        fontSize: isDesktop ? 14 : (isTablet ? 13 : 12),
                        fontWeight: FontWeight.w500,
                        color: AppColor.headingtext,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: isDesktop ? 24 : (isTablet ? 20 : 18)),
            
            // Close Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.buttonbackgroundcolor,
                  elevation: 2,
                  shadowColor: AppColor.buttonbackgroundcolor.withOpacity(0.3),
                  padding: EdgeInsets.symmetric(
                    vertical: isDesktop ? 16 : (isTablet ? 15 : 14),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onClose,
                child: Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: isDesktop ? 16 : (isTablet ? 15 : 14),
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
