import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/welcomescreen.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/screen/auth_guard.dart';
import 'package:unity/screen/login_otp_verification_screen.dart';
import 'package:unity/widgets/custom_textfield.dart';
import 'package:unity/widgets/custom_button.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';

/// LoginScreen - User authentication screen with OTP-based login
///
/// This screen is wrapped with GuestGuard to ensure:
/// - If user is logged in → Redirects to HomeScreen
/// - If user is not logged in → Shows login screen
///
/// Navigation Flow:
/// 1. User enters email and clicks "Send OTP"
/// 2. Dispatches OtpRequested event to LoginBloc
/// 3. LoginBloc calls request OTP API via AuthApiService
/// 4. On success: Shows OTP input field
/// 5. User enters OTP and clicks "Verify OTP"
/// 6. Dispatches OtpVerified event to LoginBloc
/// 7. LoginBloc calls verify OTP API and saves token via AuthApiService
/// 8. On success: Navigate to HomeScreen
/// 9. On failure: Show error message via SnackBar
///
/// Token Handling:
/// - Token is automatically saved by AuthApiService after successful OTP verification
/// - Token is stored in SharedPreferences via AuthStorage
/// - AuthBloc is updated with AuthLoggedIn event to sync auth state
/// - Token will be used for all subsequent API calls via ApiService
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isDemoUser = false;

  final List<String> _demoEmails = [
    'usera125@gmail.com',
    'hardik@gmail.com',
    'harsh@gmail.com',
    'urvashi@gmail.com',
    'dhruvil@gmail.com',
    'jay@gmail.com',
    'chirag@gmail.com',
    'mohit@gmail.com',
    'rahul@gmail.com',
    'vinit@gmail.com',
    'dev1@gmail.com',
    'dev2@gmail.com',
    'dev3@gmail.com',
  ];

  static Flavor? _originalFlavor;

  @override
  void initState() {
    super.initState();
    _originalFlavor ??= AppEnvironment.flavor;
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final email = _emailController.text.trim().toLowerCase();
    final isDemo = _demoEmails.contains(email);
    if (isDemo != _isDemoUser) {
      setState(() {
        _isDemoUser = isDemo;
      });
      // Switch environment dynamically based on email
      if (isDemo) {
        AppEnvironment.flavor = Flavor.dev;
      } else {
        AppEnvironment.flavor = _originalFlavor ?? AppEnvironment.flavor;
      }
    }
  }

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
    _emailController.removeListener(_onEmailChanged);
    _emailController.dispose();
    _emailFocus.dispose();
    _passwordController.dispose();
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

  /// Handles login button press
  ///
  /// Flow:
  /// 1. Validates form fields
  /// 2. Dispatches LoginSubmitted event to LoginBloc
  /// 3. LoginBloc handles API call and state management
  void _handleLogin() {
    // Validate form fields
    if (!_formKey.currentState!.validate()) {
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

    // Dispatch LoginSubmitted event to LoginBloc
    context.read<LoginBloc>().add(
      LoginSubmitted(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        deviceName: deviceName,
      ),
    );
  }

  /// Handles send OTP button press (for normal users)
  void _handleSendOtp() {
    // Validate email field only
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Unfocus keyboard
    FocusScope.of(context).unfocus();

    // Dispatch OtpRequested event to LoginBloc
    context.read<LoginBloc>().add(
      OtpRequested(email: _emailController.text.trim()),
    );
  }

  /// Handles main button action based on demo user status
  void _handleAction() {
    if (_isDemoUser) {
      _handleLogin();
    } else {
      _handleSendOtp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;

    return GuestGuard(
      child: BlocConsumer<LoginBloc, LoginState>(
        listenWhen: (previous, current) {
          if (current is LoginSuccess) {
            return previous is LoginLoading;
          }
          return true;
        },
        listener: (context, state) {
          // Handle state changes
          if (state is OtpSent) {
            // Avoid stacking another OTP route when resend runs while OTP screen is on top.
            final route = ModalRoute.of(context);
            if (route != null && !route.isCurrent) {
              return;
            }
            Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (context) =>
                    LoginOtpVerificationScreen(email: state.email),
              ),
            );
          } else if (state is LoginSuccess) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).clearSnackBars();

            // Login successful - Update AuthBloc and navigate to HomeScreen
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

            // Navigate to HomeScreen and remove all previous routes
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(
                builder: (context) => const MainLayoutScreen(),
              ),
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
            appBar: SharedAppBar(
              backgroundColor: AppColor.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                color: Colors.black,
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (context) => const WelcomeScreen(),
                      ),
                    );
                  }
                },
              ),
            ),
            backgroundColor: Colors.white,
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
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
                                  AppAssets.peersGlobalLogo,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                ),
                              ),
                              SizedBox(height: screenHeight * 0.03),

                              /// Heading
                              Text(
                                "Welcome Back",
                                style: AppTypography.headingLarge.withColor(
                                  AppColor.headingtext,
                                ),
                              ),
                              SizedBox(height: screenHeight * 0.008),

                              Text(
                                "Log in to your account",
                                style: AppTypography.body.withColor(
                                  Colors.grey.shade600,
                                ),
                              ),
                              SizedBox(height: screenHeight * 0.05),

                              /// Email Field
                              CustomTextField(
                                controller: _emailController,
                                label: "Email Address",
                                hint: "Enter your email",
                                keyboardType: TextInputType.emailAddress,
                                validator: _validateEmail,
                                focusNode: _emailFocus,
                                onSubmitted: (value) {
                                  if (_isDemoUser) {
                                    _passwordFocus.requestFocus();
                                  } else {
                                    _handleAction();
                                  }
                                },
                              ),

                              if (_isDemoUser) ...[
                                SizedBox(height: screenHeight * 0.025),

                                /// Password Field
                                CustomTextField(
                                  controller: _passwordController,
                                  label: "Password",
                                  hint: "Enter your password",
                                  obscureText: true,
                                  focusNode: _passwordFocus,
                                  onSubmitted: (value) {
                                    _handleAction();
                                  },
                                ),
                              ],

                              SizedBox(height: screenHeight * 0.04),

                              /// Action Button
                              CustomButton(
                                text: _isDemoUser ? "Log In" : "Send OTP",
                                onPressed: _handleAction,
                                isLoading: isLoading,
                                backgroundColor: AppColor.buttonbackgroundcolor,
                                height: screenHeight * 0.065,
                              ),

                              SizedBox(height: screenHeight * 0.03),

                              /// Signup Link
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Don't have an account? ",
                                    style: AppTypography.body,
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const RegisterScreen(),
                                        ),
                                      );
                                    },
                                    child: Text(
                                      "Sign up",
                                      style: AppTypography.body.bold.withColor(
                                        AppColor.buttonbackgroundcolor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              SizedBox(height: screenHeight * 0.02),

                              const AuthTermsConditionsWidget(),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
