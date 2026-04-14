import 'package:flutter/material.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/services/auth_api_service.dart';
import 'package:unity/services/push_notification_service.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/custom_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// RegisterScreen - User registration screen
/// 
/// Navigation Flow:
/// 1. User fills registration form with all required fields
/// 2. On successful registration, token is saved via AuthStorage
/// 3. User is navigated to HomeScreen
/// 4. On failure, error message is shown via SnackBar
/// 
/// Token Handling:
/// - Token is automatically saved by AuthApiService after successful registration
/// - Token is stored in SharedPreferences via AuthStorage
/// - Token will be used for all subsequent API calls via ApiService
class RegisterScreenNew extends StatefulWidget {
  const RegisterScreenNew({super.key});

  @override
  State<RegisterScreenNew> createState() => _RegisterScreenNewState();
}

class _RegisterScreenNewState extends State<RegisterScreenNew> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Form Controllers
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _companyNameController = TextEditingController();
  final _designationController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Focus Nodes
  final _firstNameFocus = FocusNode();
  final _lastNameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _companyNameFocus = FocusNode();
  final _designationFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmPasswordFocus = FocusNode();

  // Loading state
  bool _isLoading = false;

  // Auth service
  final AuthApiService _authService = AuthApiService();

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _companyNameController.dispose();
    _designationController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _firstNameFocus.dispose();
    _lastNameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _companyNameFocus.dispose();
    _designationFocus.dispose();
    _passwordFocus.dispose();
    _confirmPasswordFocus.dispose();
    super.dispose();
  }

  /// Validates name field
  String? _validateName(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    if (value.length < 2) {
      return '$fieldName must be at least 2 characters';
    }
    return null;
  }

  /// Validates email format
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  /// Validates phone number
  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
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
  }

  /// Validates password (optional; if provided must be at least 6 characters)
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validates confirm password when a password is entered
  String? _validateConfirmPassword(String? value) {
    final pw = _passwordController.text;
    if (pw.isEmpty) {
      return null;
    }
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != pw) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// Handles register button press
  /// 
  /// Flow:
  /// 1. Validates all form fields
  /// 2. Validates password match
  /// 3. Calls register API via AuthApiService
  /// 4. On success: Token is saved automatically, navigate to HomeScreen
  /// 5. On failure: Show error message via SnackBar
  Future<void> _handleRegister() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final pw = _passwordController.text.trim();
    final pwc = _confirmPasswordController.text.trim();
    if (pw.isNotEmpty && pwc != pw) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Passwords do not match'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _confirmPasswordFocus.requestFocus();
      return;
    }

    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      // Call register API
      // Token is automatically saved by AuthApiService on success
      final result = await _authService.register(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        companyName: _companyNameController.text.trim(),
        designation: _designationController.text.trim(),
        password: pw.isEmpty ? null : pw,
        passwordConfirmation: pw.isEmpty ? null : pwc,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        if (result['success'] == true) {
          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registration successful!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Send FCM token to backend so push notifications can target this device
          PushNotificationService.instance.sendTokenToBackendIfLoggedIn();

          // Navigate to HomeScreen and remove all previous routes
          // This ensures user cannot go back to register screen
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (Route<dynamic> route) => false,
          );
        } else {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'Registration failed'),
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
            content: Text('An error occurred: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColor.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          color: Colors.black,
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const WelcomeScreen(),
              ),
            );
          },
        ),
        title: Text(
          'Register',
          style: AppTypography.appBarTitle.copyWith(
            color: AppColor.headingtext,
          ),
        ),
      ),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: screenHeight * 0.02),

                  /// First Name
                  CustomTextField(
                    controller: _firstNameController,
                    label: "First Name",
                    hint: "Enter your first name",
                    validator: (value) => _validateName(value, 'First name'),
                    focusNode: _firstNameFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_lastNameFocus);
                    },
                    textCapitalization: TextCapitalization.words,
                  ),

                  const SizedBox(height: 20),

                  /// Last Name
                  CustomTextField(
                    controller: _lastNameController,
                    label: "Last Name",
                    hint: "Enter your last name",
                    validator: (value) => _validateName(value, 'Last name'),
                    focusNode: _lastNameFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_emailFocus);
                    },
                    textCapitalization: TextCapitalization.words,
                  ),

                  const SizedBox(height: 20),

                  /// Email
                  CustomTextField(
                    controller: _emailController,
                    label: "Email Address",
                    hint: "you@example.com",
                    keyboardType: TextInputType.emailAddress,
                    validator: _validateEmail,
                    focusNode: _emailFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_phoneFocus);
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Phone
                  CustomTextField(
                    controller: _phoneController,
                    label: "Phone Number",
                    hint: "Enter your phone number",
                    keyboardType: TextInputType.phone,
                    validator: _validatePhone,
                    focusNode: _phoneFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_companyNameFocus);
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Company Name
                  CustomTextField(
                    controller: _companyNameController,
                    label: "Company Name",
                    hint: "Enter your company name",
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Company name is required';
                      }
                      return null;
                    },
                    focusNode: _companyNameFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_designationFocus);
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Designation
                  CustomTextField(
                    controller: _designationController,
                    label: "Designation",
                    hint: "Enter your designation",
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Designation is required';
                      }
                      return null;
                    },
                    focusNode: _designationFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_passwordFocus);
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Password
                  CustomTextField(
                    controller: _passwordController,
                    label: "Password",
                    hint: "Enter your password",
                    obscureText: true,
                    validator: _validatePassword,
                    focusNode: _passwordFocus,
                    onSubmitted: (value) {
                      FocusScope.of(context).requestFocus(_confirmPasswordFocus);
                    },
                  ),

                  const SizedBox(height: 20),

                  /// Confirm Password
                  CustomTextField(
                    controller: _confirmPasswordController,
                    label: "Confirm Password",
                    hint: "Re-enter your password",
                    obscureText: true,
                    validator: _validateConfirmPassword,
                    focusNode: _confirmPasswordFocus,
                    onSubmitted: (value) {
                      _handleRegister();
                    },
                  ),

                  SizedBox(height: screenHeight * 0.04),

                  /// Register Button
                  CustomButton(
                    text: "Register",
                    onPressed: _handleRegister,
                    isLoading: _isLoading,
                    backgroundColor: AppColor.buttonbackgroundcolor,
                  ),

                  SizedBox(height: screenHeight * 0.02),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

