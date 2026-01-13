import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/bloc/register/register_bloc.dart';
import 'package:unity/bloc/register/register_event.dart';
import 'package:unity/bloc/register/register_state.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/screen/auth_guard.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/utils/token_helper.dart';

/// RegisterScreen - User registration screen
/// 
/// This screen is wrapped with GuestGuard to ensure:
/// - If user is logged in → Redirects to HomeScreen
/// - If user is not logged in → Shows register screen
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Form Controllers
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _businessController = TextEditingController();
  final _positionController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Focus Nodes for better UX
  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _businessFocus = FocusNode();
  final _positionFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  // Password visibility
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _businessController.dispose();
    _positionController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _businessFocus.dispose();
    _positionFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  // Adaptive breakpoints
  bool _isSmallPhone(double width) => width < 360;
  bool _isPhone(double width) => width >= 360 && width < 600;
  bool _isTablet(double width) => width >= 600 && width < 900;
  bool _isDesktop(double width) => width >= 900;
  bool _isLandscape(double width, double height) => width > height;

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

    // Adaptive spacing based on device and orientation
    double getAdaptiveSpacing(double baseSpacing) {
      if (isLandscape && !isDesktop) {
        return baseSpacing * 0.6; // Reduce spacing in landscape
      }
      if (isSmallPhone) {
        return baseSpacing * 0.8; // Reduce spacing on small phones
      }
      if (isDesktop) {
        return baseSpacing * 1.2; // Increase spacing on desktop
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

    return GuestGuard(
      child: Scaffold(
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                        SizedBox(height: getAdaptiveSpacing(h * 0.025)),

                        // Form Fields
                        _buildFormFields(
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

                        // Register Button
                        _buildRegisterButton(
                          w,
                          h,
                          isTablet,
                          isDesktop,
                          isLandscape,
                          isSmallPhone,
                          textScaleFactor,
                        ),

                        SizedBox(height: getAdaptiveSpacing(h * 0.015)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Create Account",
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
          "Fill in your details to get started",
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

  Widget _buildFormFields(
    double w,
    double h,
    bool isTablet,
    bool isDesktop,
    bool isLandscape,
    bool isSmallPhone,
    double textScaleFactor,
    double Function(double) getAdaptiveSpacing,
  ) {
    double getFieldSpacing() {
      if (isLandscape && !isDesktop) return h * 0.015;
      if (isSmallPhone) return h * 0.018;
      return h * 0.022;
    }

    double getLabelSpacing() {
      if (isLandscape && !isDesktop) return h * 0.005;
      return h * 0.008;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // First Name
        _buildFieldLabel("First Name", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _firstNameController,
          focusNode: _firstNameFocus,
          nextFocus: _lastNameFocus,
          icon: Icons.person_outline,
          hint: "Enter first name",
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'First name is required';
            }
            return null;
          },
        ),
        SizedBox(height: getFieldSpacing()),

        // Last Name
        _buildFieldLabel("Last Name", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _lastNameController,
          focusNode: _lastNameFocus,
          nextFocus: _emailFocus,
          icon: Icons.person_outline,
          hint: "Enter last name",
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Last name is required';
            }
            return null;
          },
        ),
        SizedBox(height: getFieldSpacing()),

        // Email
        _buildFieldLabel("Email", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _emailController,
          focusNode: _emailFocus,
          nextFocus: _phoneFocus,
          icon: Icons.email_outlined,
          hint: "you@example.com",
          keyboardType: TextInputType.emailAddress,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Email is required';
            }
            final trimmedValue = value.trim();
            final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
            if (!emailRegex.hasMatch(trimmedValue)) {
              return 'Please enter a valid email address';
            }
            return null;
          },
        ),
        SizedBox(height: getFieldSpacing()),

        // Phone Number
        _buildFieldLabel("Phone Number", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _phoneController,
          focusNode: _phoneFocus,
          nextFocus: _businessFocus,
          icon: Icons.phone_outlined,
          hint: "+91 9876543210",
          keyboardType: TextInputType.phone,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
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
        ),
        SizedBox(height: getFieldSpacing()),

        // Business Name
        _buildFieldLabel("Business Name", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _businessController,
          focusNode: _businessFocus,
          nextFocus: _positionFocus,
          icon: Icons.business_outlined,
          hint: "Enter business name",
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.words,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Business name is required';
            }
            return null;
          },
        ),
        SizedBox(height: getFieldSpacing()),

        // Position
        _buildFieldLabel("Position", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildCustomField(
          controller: _positionController,
          focusNode: _positionFocus,
          nextFocus: _passwordFocus,
          icon: Icons.work_outline,
          hint: "Your position",
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.words,
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Position is required';
            }
            return null;
          },
        ),
        SizedBox(height: getFieldSpacing()),

        // Password
        _buildFieldLabel("Password", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildPasswordField(
          controller: _passwordController,
          focusNode: _passwordFocus,
          nextFocus: _confirmPasswordFocus,
          hint: "Enter password",
          obscureText: _obscurePassword,
          onToggleVisibility: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
        ),
        SizedBox(height: getFieldSpacing()),

        // Confirm Password
        _buildFieldLabel("Confirm Password", w, isTablet, isDesktop, isSmallPhone, textScaleFactor),
        SizedBox(height: getLabelSpacing()),
        _buildPasswordField(
          controller: _confirmPasswordController,
          focusNode: _confirmPasswordFocus,
          nextFocus: null,
          hint: "Confirm password",
          obscureText: _obscureConfirmPassword,
          onToggleVisibility: () {
            setState(() {
              _obscureConfirmPassword = !_obscureConfirmPassword;
            });
          },
          w: w,
          isTablet: isTablet,
          isDesktop: isDesktop,
          isSmallPhone: isSmallPhone,
          textScaleFactor: textScaleFactor,
          isConfirmPassword: true,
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

  Widget _buildCustomField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? nextFocus,
    required IconData icon,
    required String hint,
    required double w,
    required bool isTablet,
    required bool isDesktop,
    required bool isSmallPhone,
    required double textScaleFactor,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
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
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      validator: validator,
      style: TextStyle(
        fontSize: getFieldFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: AppColor.headingtext,
      ),
      onFieldSubmitted: (value) {
        if (nextFocus != null) {
          FocusScope.of(context).requestFocus(nextFocus);
        } else {
          focusNode.unfocus();
        }
      },
      decoration: InputDecoration(
        prefixIcon: Icon(
          icon,
          color: Colors.grey.shade600,
          size: getIconSize(),
        ),
        hintText: hint,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }

  Widget _buildRegisterButton(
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

    return BlocConsumer<RegisterBloc, RegisterState>(
      listener: (context, state) async {
        if (state is RegisterSuccess) {
          // CRITICAL: Save token using AuthStorage (used by ApiService) with verification
          // This ensures the token is properly saved and available for all API calls
          if (state.token != null && state.token!.isNotEmpty) {
            try {
              // Save token using AuthStorage with verification
              // This is the same storage that ApiService uses to get tokens
              final authStorage = AuthStorage();
              await authStorage.saveToken(state.token!);
              
              // Verify token was saved correctly
              final savedToken = await authStorage.getToken();
              if (savedToken == null || savedToken.isEmpty) {
                // Token save failed - show error
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to save authentication token. Please try logging in.'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 3),
                    ),
                  );
                }
                return;
              }
              
              // Also update AuthBloc state for consistency
              context.read<AuthBloc>().add(AuthLoggedIn(state.token!));
              
              // Wait a moment to ensure token is fully persisted
              await Future.delayed(const Duration(milliseconds: 200));
              
              // Navigate to HomeScreen
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                  (route) => false, // Remove all previous routes
                );
                
                // Show success message on HomeScreen
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Registration Successful!'),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                });
              }
            } catch (e) {
              // Error saving token
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error saving authentication: ${e.toString()}'),
                    backgroundColor: Colors.red,
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          } else {
            // No token in response - registration succeeded but no token
            // User might need to login separately
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Registration successful, but no token received. Please login.'),
                  backgroundColor: Colors.orange,
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          }
        } else if (state is RegisterFailure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is RegisterLoading;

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
              disabledBackgroundColor: Colors.grey.shade300,
            ),
            onPressed: isLoading
                ? null
                : () {
                    // Validate form
                    if (!_formKey.currentState!.validate()) {
                      return;
                    }

                    // Validate password match
                    final password = _passwordController.text;
                    final confirmPassword = _confirmPasswordController.text;

                    if (password != confirmPassword) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Passwords Do Not Match'),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      _confirmPasswordFocus.requestFocus();
                      return;
                    }

                    FocusScope.of(context).unfocus();

                    // Dispatch BLoC event
                    context.read<RegisterBloc>().add(
                          RegisterSubmitted(
                            firstName: _firstNameController.text.trim(),
                            lastName: _lastNameController.text.trim(),
                            email: _emailController.text.trim(),
                            phone: _phoneController.text.trim(),
                            companyName: _businessController.text.trim(),
                            designation: _positionController.text.trim(),
                            password: password,
                            passwordConfirmation: confirmPassword,
                          ),
                        );
                  },
            child: isLoading
                ? SizedBox(
                    height: getButtonHeight() * 0.5,
                    width: getButtonHeight() * 0.5,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    "Register",
                    style: TextStyle(
                      fontSize: getButtonFontSize() * textScaleFactor,
                      fontWeight: FontWeight.w600,
                      color: AppColor.white,
                      letterSpacing: 0.5,
                    ),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required FocusNode? nextFocus,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    required double w,
    required bool isTablet,
    required bool isDesktop,
    required bool isSmallPhone,
    required double textScaleFactor,
    bool isConfirmPassword = false,
  }) {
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
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: TextInputType.visiblePassword,
      style: TextStyle(
        fontSize: getFieldFontSize() * textScaleFactor,
        fontWeight: FontWeight.w400,
        color: AppColor.headingtext,
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return isConfirmPassword
              ? 'Please confirm your password'
              : 'Please enter a password';
        }
        if (!isConfirmPassword) {
          // Password field validation only
          if (value.length < 6) {
            return 'Password must be at least 6 characters';
          }
        }
        return null;
      },
      onFieldSubmitted: (value) {
        if (nextFocus != null) {
          FocusScope.of(context).requestFocus(nextFocus);
        } else {
          focusNode.unfocus();
        }
      },
      decoration: InputDecoration(
        prefixIcon: Icon(
          Icons.lock_outline,
          color: Colors.grey.shade600,
          size: getIconSize(),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            color: Colors.grey.shade600,
            size: getIconSize(),
          ),
          onPressed: onToggleVisibility,
        ),
        hintText: hint,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(getBorderRadius()),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
      ),
    );
  }
}
