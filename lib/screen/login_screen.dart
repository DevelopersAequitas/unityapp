import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/screen/forgot_password_screen.dart';
import 'package:unity/screen/register_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/auth_guard.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/custom_button.dart';
import 'package:unity/theme/color/app_color.dart';

/// LoginScreen - User authentication screen with BLoC
/// 
/// This screen is wrapped with GuestGuard to ensure:
/// - If user is logged in → Redirects to HomeScreen
/// - If user is not logged in → Shows login screen
/// 
/// Navigation Flow:
/// 1. User enters email and password
/// 2. Dispatches LoginSubmitted event to LoginBloc
/// 3. LoginBloc calls API and saves token via AuthApiService
/// 4. On success: Navigate to HomeScreen
/// 5. On failure: Show error message via SnackBar
/// 
/// Token Handling:
/// - Token is automatically saved by AuthApiService after successful login
/// - Token is stored in SharedPreferences via AuthStorage
/// - AuthBloc is updated with AuthLoggedIn event to sync auth state
/// - Token will be used for all subsequent API calls via ApiService
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Form Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Focus Nodes
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  /// Validates email format
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    
    // Basic email validation regex
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    
    return null;
  }

  /// Validates password
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    
    return null;
  }

  /// Handles login button press
  /// 
  /// Flow:
  /// 1. Validates form fields
  /// 2. Dispatches LoginSubmitted event to LoginBloc
  /// 3. LoginBloc handles API call and state management
  /// 4. BlocConsumer listens to state changes and handles navigation
  void _handleLogin() {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    // Dispatch LoginSubmitted event to LoginBloc
    // LoginBloc will handle API call and emit appropriate states
    context.read<LoginBloc>().add(
          LoginSubmitted(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;

    return GuestGuard(
      child: BlocConsumer<LoginBloc, LoginState>(
      listener: (context, state) {
        // Handle state changes
        if (state is LoginSuccess) {
          // Update AuthBloc with logged in state
          // This ensures auth state is synchronized across the app
          if (state.token != null && state.token!.isNotEmpty) {
            if (context.mounted) {
              context.read<AuthBloc>().add(AuthLoggedIn(state.token!));
            }
          } else {
            // If token is null, try to get it from storage
            // AuthApiService should have saved it already
            AuthStorage().getToken().then((token) {
              if (token != null && token.isNotEmpty && context.mounted) {
                context.read<AuthBloc>().add(AuthLoggedIn(token));
              }
            });
          }

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Login successful!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );

          // Navigate to HomeScreen and remove all previous routes
          // This ensures user cannot go back to login screen
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const HomeScreen()),
            (Route<dynamic> route) => false,
          );
        } else if (state is LoginFailure) {
          // Show error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        // Determine loading state
        final isLoading = state is LoginLoading;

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
          ),
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: LayoutBuilder(builder: (context, constraints) {
                  // Limit max width for large tablets / desktops
                  double contentWidth = constraints.maxWidth > 500
                      ? 450
                      : constraints.maxWidth * 0.90;

                  return Container(
                    width: contentWidth,
                    padding: EdgeInsets.only(
                      top: screenHeight * 0.02,
                      bottom: screenHeight * 0.03,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                      /// LOGO
                      Container(
                        constraints: BoxConstraints(
                          maxHeight: screenHeight * 0.15,
                          maxWidth: screenWidth * 0.35,
                        ),
                        padding: const EdgeInsets.all(8),
                        alignment: Alignment.center,
                        child: Image.asset(
                          "assets/Peers Global Unity Logo.png",
                          fit: BoxFit.contain,
                          alignment: Alignment.center,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.03),

                      /// Heading
                      Text(
                        "Welcome Back",
                        style: TextStyle(
                          fontSize: screenWidth * 0.065,
                          fontWeight: FontWeight.w700,
                          color: AppColor.headingtext,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.008),

                      Text(
                        "Log in to your account",
                        style: TextStyle(
                          fontSize: screenWidth * 0.035,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.05),

                      /// Email Field
                      CustomTextField(
                        controller: _emailController,
                        label: "Email Address",
                        hint: "you@example.com",
                        keyboardType: TextInputType.emailAddress,
                        validator: _validateEmail,
                        focusNode: _emailFocus,
                        onSubmitted: (value) {
                          FocusScope.of(context).requestFocus(_passwordFocus);
                        },
                      ),

                      SizedBox(height: screenHeight * 0.025),

                      /// Password Field
                      CustomTextField(
                        controller: _passwordController,
                        label: "Password",
                        hint: "Enter your password",
                        obscureText: true,
                        validator: _validatePassword,
                        focusNode: _passwordFocus,
                        onSubmitted: (value) {
                          _handleLogin();
                        },
                      ),

                      SizedBox(height: screenHeight * 0.015),

                      /// Forgot Password Link
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: Text(
                            "Forgot Password?",
                            style: TextStyle(
                              fontSize: screenWidth * 0.035,
                              fontWeight: FontWeight.w500,
                              color: AppColor.buttonbackgroundcolor,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColor.buttonbackgroundcolor,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: screenHeight * 0.04),

                      /// Login Button
                      CustomButton(
                        text: "Login",
                        onPressed: _handleLogin,
                        isLoading: isLoading,
                        backgroundColor: AppColor.buttonbackgroundcolor,
                        height: screenHeight * 0.065,
                        fontSize: screenWidth * 0.045,
                      ),

                      SizedBox(height: screenHeight * 0.03),

                      /// Signup Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: TextStyle(fontSize: screenWidth * 0.035),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const RegisterScreen(),
                                ),
                              );
                            },
                            child: Text(
                              "Sign up",
                              style: TextStyle(
                                fontSize: screenWidth * 0.038,
                                color: AppColor.buttonbackgroundcolor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),

                          SizedBox(height: screenHeight * 0.02),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      },
      ),
    );
  }
}
