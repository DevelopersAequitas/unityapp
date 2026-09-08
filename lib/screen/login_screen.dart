import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:country_state_city/country_state_city.dart' as csc;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/login/login_bloc.dart';
import 'package:unity/bloc/login/login_event.dart';
import 'package:unity/bloc/login/login_state.dart';
import 'package:unity/bloc/auth/auth_bloc.dart';
import 'package:unity/bloc/auth/auth_event.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/app_config_service.dart';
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
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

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

  List<String> get _demoEmails => AppEnvironment.devPasswordEmails;

  static Flavor? _originalFlavor;

  @override
  void initState() {
    super.initState();
    _originalFlavor ??= AppEnvironment.flavor;
    _emailController.addListener(_onEmailChanged);
    // Fetch configuration immediately to reflect any admin panel changes
    AppConfigService.instance.fetchFromServer();
  }

  void _onEmailChanged() {
    final input = _emailController.text.trim().toLowerCase();

    // Check if email is in dev environment list
    final isDevEmail = AppEnvironment.devEmails.contains(input);

    // Check if it is a demo email (uses password login bypass)
    final isDemoEmail = _demoEmails.contains(input);

    // Check if it is a demo phone (uses dev environment OTP flow)
    String cleanedPhone = input.replaceAll(RegExp(r'[^\d]'), '');
    final last10 = cleanedPhone.length >= 10
        ? cleanedPhone.substring(cleanedPhone.length - 10)
        : cleanedPhone;
    final isDemoPhone =
        last10.length == 10 &&
        AppEnvironment.devPhones.any(
          (p) => p.replaceAll(RegExp(r'[^\d]'), '').endsWith(last10),
        );

    // Only show password fields for demo email users, not phone users
    if (isDemoEmail != _isDemoUser) {
      setState(() {
        _isDemoUser = isDemoEmail;
      });
    }

    // Switch environment dynamically based on email or phone
    final targetFlavor = kDebugMode
        ? Flavor.dev
        : ((isDevEmail || isDemoPhone)
            ? Flavor.dev
            : (_originalFlavor ?? Flavor.prod));
    if (AppEnvironment.flavor != targetFlavor) {
      AppEnvironment.flavor = targetFlavor;
      debugPrint(
        '[LoginScreen] Switched AppEnvironment.flavor to: $targetFlavor',
      );
    }
  }

  bool _isDigitsOnly(String input) {
    final clean = input.trim();
    if (clean.isEmpty) return false;
    return RegExp(r'^\+?\d+$').hasMatch(clean);
  }

  // Form key for validation
  final _formKey = GlobalKey<FormState>();

  // Form Controllers
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Selected Country Code for phone input (Default: India +91 / 🇮🇳)
  String _selectedCountryCode = '+91';
  String _selectedCountryFlag = '🇮🇳';

  void _showCountryPicker() async {
    final countries = await csc.getAllCountries();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SearchableCountryPickerBottomSheet(
          countries: countries,
          onSelected: (csc.Country country) {
            final code = country.phoneCode.startsWith('+')
                ? country.phoneCode
                : '+${country.phoneCode}';
            final flag = _countryCodeToEmoji(country.isoCode);
            setState(() {
              _selectedCountryCode = code;
              _selectedCountryFlag = flag.isNotEmpty ? flag : '🌐';
            });
          },
        );
      },
    );
  }

  String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '';
    try {
      int firstLetter =
          countryCode.toUpperCase().codeUnitAt(0) - 0x41 + 0x1F1E6;
      int secondLetter =
          countryCode.toUpperCase().codeUnitAt(1) - 0x41 + 0x1F1E6;
      return String.fromCharCode(firstLetter) +
          String.fromCharCode(secondLetter);
    } catch (_) {
      return '';
    }
  }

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

  /// Validates email or phone format
  String? _validateInput(String? value) {
    final isFampreneur = AppEnvironment.product == Product.fampreneur;
    if (value == null || value.trim().isEmpty) {
      return isFampreneur ? 'Email address is required' : 'Email or mobile number is required';
    }

    final trimmed = value.trim();
    if (isFampreneur || trimmed.contains('@')) {
      // Basic email validation regex
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(trimmed)) {
        return 'Please enter a valid email address';
      }
    } else {
      // Check if it is a phone number
      final digits = trimmed.replaceAll(RegExp(r'[^\d]'), '');
      if (digits.length < 10) {
        return 'Please enter a valid 10-digit mobile number';
      }
      if (trimmed.contains(RegExp(r'[a-zA-Z]'))) {
        return 'Please enter a valid email or mobile number';
      }
      // Warning/Check if country code is missing when full raw string has no + prefix and 10 digits
      if (!trimmed.startsWith('+') && digits.length == 10) {
        // Will auto-append +91 in OTP request flow
      }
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
        emailOrPhone: _emailController.text.trim(),
        password: _passwordController.text,
        deviceName: deviceName,
      ),
    );
  }

  /// Handles send OTP button press (for normal users)
  void _handleSendOtp() {
    // Unfocus keyboard immediately
    FocusScope.of(context).unfocus();
    FocusManager.instance.primaryFocus?.unfocus();

    // Validate fields
    if (!_formKey.currentState!.validate()) {
      return;
    }

    String input = _emailController.text.trim();
    if (_isDigitsOnly(input)) {
      if (!input.startsWith('+')) {
        final cleanCode = _selectedCountryCode.startsWith('+')
            ? _selectedCountryCode
            : '+$_selectedCountryCode';
        input = '$cleanCode$input';
      }
    }

    // Dispatch OtpRequested event to LoginBloc
    context.read<LoginBloc>().add(OtpRequested(emailOrPhone: input));
  }

  /// Handles main button action based on demo user status
  void _handleAction() {
    FocusScope.of(context).unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    if (_isDemoUser) {
      _handleLogin();
    } else {
      _handleSendOtp();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenHeight = MediaQuery.of(context).size.height;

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
            // Close keyboard first
            FocusManager.instance.primaryFocus?.unfocus();
            // Small delay to let keyboard start closing, then show bottom sheet
            Future.delayed(const Duration(milliseconds: 150), () {
              if (!context.mounted) return;
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                barrierColor: Colors.black.withValues(alpha: 0.5),
                builder: (context) => LoginOtpVerificationScreen(
                  emailOrPhone: state.emailOrPhone,
                ),
              );
            });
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
            // Show error message using standard AppSnackBar
            AppSnackBar.showError(context, state.message);
          }
        },
        builder: (context, state) {
          // Determine loading state
          final isLoading = state is LoginLoading;

          return Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              top: false,
              bottom: false,
              child: Stack(
                children: [
                  // 1. Pastel Background Painter
                  Positioned.fill(
                    child: CustomPaint(painter: WelcomeBackgroundPainter()),
                  ),

                  // 2. World Map SVG Overlay
                  Positioned(
                    top: screenHeight * 0.04,
                    left: 16,
                    right: 16,
                    child: Opacity(
                      opacity: 0.42,
                      child: SvgPicture.asset(
                        'assets/world_map.svg',
                        height: 180,
                        fit: BoxFit.contain,
                        colorFilter: ColorFilter.mode(
                          AppColor.primary.withValues(alpha: 0.45),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),

                  // 3. Main Scrollable Content
                  Positioned.fill(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          double contentWidth = constraints.maxWidth > 500
                              ? 450
                              : constraints.maxWidth * 0.90;

                          final bool isPhoneNumber = AppEnvironment.product != Product.fampreneur && _isDigitsOnly(
                            _emailController.text,
                          );

                          return Center(
                            child: Container(
                              width: contentWidth,
                              padding: EdgeInsets.only(
                                top: screenHeight * 0.35,
                                bottom: screenHeight * 0.04,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    /// App Icon Badge (Matching WelcomeScreen)
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.4,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(22),
                                        child: AppAssets.getDynamicLogo(
                                          height: 100,
                                          width: 100,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: screenHeight * 0.04),

                                    /// Heading
                                    Text(
                                      "Welcome Back",
                                      style: AppTypography.h2.bold.withColor(
                                        AppColor.headingtext,
                                      ),
                                    ),
                                    const SizedBox(height: 6),

                                    Text(
                                      "Log in to your account",
                                      style: AppTypography.bodyMedium.withColor(
                                        Colors.grey.shade600,
                                      ),
                                    ),
                                    SizedBox(height: screenHeight * 0.04),

                                    /// Email or Mobile Number Field
                                    CustomTextField(
                                      controller: _emailController,
                                      label: AppEnvironment.product == Product.fampreneur
                                          ? "EMAIL ADDRESS"
                                          : "EMAIL ADDRESS OR PHONE NUMBER",
                                      hint: AppEnvironment.product == Product.fampreneur
                                          ? "e.g. name@company.com"
                                          : "e.g. +91 1111111111 or name@company.com",
                                      keyboardType: TextInputType.emailAddress,
                                      validator: _validateInput,
                                      focusNode: _emailFocus,
                                      prefixIcon: isPhoneNumber
                                          ? GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTap: _showCountryPicker,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 12,
                                                  right: 8,
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Text(
                                                      '$_selectedCountryFlag $_selectedCountryCode',
                                                      style: AppTypography
                                                          .bodyMedium
                                                          .bold
                                                          .withColor(
                                                            AppColor
                                                                .textHeading,
                                                          ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Icon(
                                                      Icons
                                                          .keyboard_arrow_down_rounded,
                                                      size: 18,
                                                      color:
                                                          Colors.grey.shade600,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Container(
                                                      height: 20,
                                                      width: 1,
                                                      color:
                                                          Colors.grey.shade300,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )
                                          : const Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 12.0,
                                              ),
                                              child: Icon(
                                                Icons.person_outline_rounded,
                                                color: Color(0xFF94A3B8),
                                                size: 22,
                                              ),
                                            ),
                                      onChanged: (val) {
                                        setState(() {});
                                      },
                                      onSubmitted: (value) {
                                        if (_isDemoUser) {
                                          _passwordFocus.requestFocus();
                                        } else {
                                          _handleAction();
                                        }
                                      },
                                    ),

                                    if (isPhoneNumber) ...[
                                      const SizedBox(height: 6),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            left: 12,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.info_outline_rounded,
                                                size: 13,
                                                color: AppColor.primary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Country code ($_selectedCountryCode) will be included with your number.',
                                                style: AppTypography
                                                    .captionSmall
                                                    .copyWith(
                                                      color: AppColor.primary,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],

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
                                    Builder(
                                      builder: (context) {
                                        final inputText = _emailController.text
                                            .trim();
                                        final bool isValidInput =
                                            _validateInput(inputText) == null;

                                        return CustomButton(
                                          text: _isDemoUser
                                              ? "Log In"
                                              : "Send OTP",
                                          trailingIcon: _isDemoUser
                                              ? null
                                              : Icons.arrow_forward_rounded,
                                          onPressed: isValidInput
                                              ? _handleAction
                                              : null,
                                          isLoading: isLoading,
                                          backgroundColor: isValidInput
                                              ? AppColor.buttonbackgroundcolor
                                              : const Color(0xFF94A3B8),
                                          height: 54,
                                        );
                                      },
                                    ),

                                    SizedBox(height: screenHeight * 0.03),

                                    /// Signup Link
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                                            style: AppTypography.body.bold
                                                .withColor(
                                                  AppColor
                                                      .buttonbackgroundcolor,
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
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // 4. Floating Back Button (Topmost layer in Stack)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 10,
                    left: 16,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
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
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_sharp,
                            color: AppColor.textHeading,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SearchableCountryPickerBottomSheet extends StatefulWidget {
  final List<csc.Country> countries;
  final ValueChanged<csc.Country> onSelected;

  const _SearchableCountryPickerBottomSheet({
    required this.countries,
    required this.onSelected,
  });

  @override
  State<_SearchableCountryPickerBottomSheet> createState() =>
      _SearchableCountryPickerBottomSheetState();
}

class _SearchableCountryPickerBottomSheetState
    extends State<_SearchableCountryPickerBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<csc.Country> _filteredCountries = [];

  @override
  void initState() {
    super.initState();
    _filteredCountries = List.from(widget.countries);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterCountries(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredCountries = List.from(widget.countries);
      } else {
        _filteredCountries = widget.countries.where((c) {
          final nameMatch = c.name.toLowerCase().contains(q);
          final codeMatch = c.phoneCode.replaceAll('+', '').contains(q);
          final isoMatch = c.isoCode.toLowerCase().contains(q);
          return nameMatch || codeMatch || isoMatch;
        }).toList();
      }
    });
  }

  String _countryCodeToEmoji(String countryCode) {
    if (countryCode.length != 2) return '';
    try {
      int firstLetter =
          countryCode.toUpperCase().codeUnitAt(0) - 0x41 + 0x1F1E6;
      int secondLetter =
          countryCode.toUpperCase().codeUnitAt(1) - 0x41 + 0x1F1E6;
      return String.fromCharCode(firstLetter) +
          String.fromCharCode(secondLetter);
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      margin: EdgeInsets.only(bottom: keyboardHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text('Select Country Code', style: AppTypography.headingMedium.bold),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: _filterCountries,
            decoration: InputDecoration(
              hintText: 'Search country or dial code...',
              prefixIcon: const Icon(Icons.search),
              hintStyle: AppTypography.inputHint.withColor(
                Colors.grey.shade400,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE2E8F0),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColor.primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCountries.length,
              itemBuilder: (context, index) {
                final country = _filteredCountries[index];
                final code = country.phoneCode.startsWith('+')
                    ? country.phoneCode
                    : '+${country.phoneCode}';
                final flag = _countryCodeToEmoji(country.isoCode);
                return ListTile(
                  leading: Text(flag, style: const TextStyle(fontSize: 24)),
                  title: Text(country.name, style: AppTypography.bodyMedium),
                  trailing: Text(code, style: AppTypography.bodyMedium.bold),
                  onTap: () {
                    widget.onSelected(country);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
