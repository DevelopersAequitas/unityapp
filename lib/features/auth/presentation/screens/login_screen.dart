import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_environment.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../widgets/country_code_sheet.dart';
import '../widgets/login_form_section.dart';
import '../widgets/login_header.dart';
import '../widgets/login_title_section.dart';

class LoginScreen extends StatefulWidget {
  final String? initialMessage;
  final String? initialEmail;
  final String? initialPhone;
  final String? initialCountryCode;
  final bool autoSendOtp;

  const LoginScreen({
    super.key,
    this.initialMessage,
    this.initialEmail,
    this.initialPhone,
    this.initialCountryCode,
    this.autoSendOtp = false,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _passwordController;
  String _selectedChannel = 'email';
  String _selectedDialCode = '+91';
  String _selectedFlag = '🇮🇳';
  bool _isPasswordObscured = true;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _passwordController = TextEditingController();

    _emailController.addListener(_onEmailChanged);

    final prefillEmail = widget.initialEmail?.trim() ?? '';
    final prefillPhone = widget.initialPhone?.trim() ?? '';

    if (prefillEmail.isNotEmpty) {
      _selectedChannel = 'email';
      _emailController.text = prefillEmail;
    } else if (prefillPhone.isNotEmpty) {
      _selectedChannel = 'whatsapp';
      _phoneController.text = prefillPhone;
      final rawCode = widget.initialCountryCode?.trim() ?? '';
      if (rawCode.isNotEmpty) {
        final normalizedCode = rawCode.startsWith('+') ? rawCode : '+$rawCode';
        _selectedDialCode = normalizedCode;
        try {
          final found = CountryCodeSheet.fallbackCountries.firstWhere(
            (c) => c.dialCode == normalizedCode,
          );
          _selectedFlag = found.flag;
        } catch (_) {
          _selectedFlag = '🌐';
        }
      }
    }

    if (widget.initialMessage != null &&
        widget.initialMessage!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AppSnackBar.showInfo(context, widget.initialMessage!.trim());
        }
      });
    } else if (widget.autoSendOtp &&
        (prefillEmail.isNotEmpty || prefillPhone.isNotEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _onSendOtp();
        }
      });
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onEmailChanged);
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onEmailChanged() {
    // Rebuild when email changes to toggle password field for dev password emails
    if (_selectedChannel == 'email') {
      setState(() {});
    }
  }

  bool get _isPasswordMode =>
      _selectedChannel == 'email' &&
      AppEnvironment.isDevPasswordEmail(_emailController.text);

  void _onSendOtp() {
    FocusScope.of(context).unfocus();
    if (_selectedChannel == 'whatsapp') {
      final rawDigits = _phoneController.text.replaceAll(RegExp(r'[^\d]'), '');
      final code = _selectedDialCode.startsWith('+')
          ? _selectedDialCode
          : '+$_selectedDialCode';
      final fullPhone = '$code$rawDigits';
      AppEnvironment.adjustEnvironmentForIdentifier(fullPhone);
      context.read<AuthBloc>().add(
            AuthRequestOtpSubmitted(fullPhone, channel: 'whatsapp'),
          );
    } else {
      final email = _emailController.text.trim();
      AppEnvironment.adjustEnvironmentForIdentifier(email);
      context.read<AuthBloc>().add(
            AuthRequestOtpSubmitted(email, channel: 'email'),
          );
    }
  }

  void _onLoginWithPassword() {
    FocusScope.of(context).unfocus();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (password.isEmpty) {
      AppSnackBar.showError(context, 'Please enter your password.');
      return;
    }

    AppEnvironment.adjustEnvironmentForIdentifier(email);
    context.read<AuthBloc>().add(
          AuthLoginWithPasswordSubmitted(
            email: email,
            password: password,
          ),
        );
  }

  void _onCreateAccount() {
    Navigator.of(context).pushNamed(AppRoutes.authOptions);
  }

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state is AuthOtpSentSuccess) {
      AppSnackBar.showSuccess(context, state.message);
      Navigator.of(context).pushNamed(
        AppRoutes.verifyOtp,
        arguments: {
          'identifier': state.identifier,
          'email': state.identifier,
          'channel': state.channel,
        },
      );
    } else if (state is AuthVerifySuccess) {
      AppSnackBar.showSuccess(context, state.message);
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } else if (state is AuthAuthenticated) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (route) => false,
      );
    } else if (state is AuthError) {
      final raw = state.message;
      final lower = raw.toLowerCase();

      final isNetworkError = lower.contains('network') ||
          lower.contains('internet') ||
          lower.contains('connection') ||
          lower.contains('timeout') ||
          lower.contains('server is temporarily unavailable');

      final isPasswordSpecific = lower.contains('password');

      final String displayMessage;
      final SnackBarAction? action;

      if (isNetworkError || isPasswordSpecific) {
        displayMessage = raw;
        action = null;
      } else {
        displayMessage =
            "You aren't registered in our system just yet. Create your profile to unlock collaboration with inspiring entrepreneurs and start building your impact.";
        action = SnackBarAction(
          label: 'Register',
          textColor: Colors.white,
          onPressed: _onCreateAccount,
        );
      }

      AppSnackBar.showError(
        context,
        displayMessage,
        duration: const Duration(milliseconds: 4000),
        action: action,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onStateChanged,
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return Scaffold(
          body: AuthAmbientBackground(
            child: SafeArea(
              child: ResponsiveContainer(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      LoginHeader(
                        onBack: Navigator.of(context).canPop()
                            ? () => Navigator.of(context).pop()
                            : null,
                      ),
                      const SizedBox(height: 16),
                      LoginTitleSection(channel: _selectedChannel),
                      const SizedBox(height: 24),
                      LoginFormSection(
                        emailController: _emailController,
                        phoneController: _phoneController,
                        passwordController: _passwordController,
                        selectedChannel: _selectedChannel,
                        dialCode: _selectedDialCode,
                        flag: _selectedFlag,
                        isLoading: isLoading,
                        showPasswordField: _isPasswordMode,
                        isPasswordObscured: _isPasswordObscured,
                        onTogglePasswordVisibility: () {
                          setState(() {
                            _isPasswordObscured = !_isPasswordObscured;
                          });
                        },
                        onChannelChanged: (ch) =>
                            setState(() => _selectedChannel = ch),
                        onCountryChanged: (c) => setState(() {
                          _selectedDialCode = c.dialCode;
                          _selectedFlag = c.flag;
                        }),
                        onSendOtp: _onSendOtp,
                        onLoginWithPassword: _onLoginWithPassword,
                        onCreateAccount: _onCreateAccount,
                      ),
                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
