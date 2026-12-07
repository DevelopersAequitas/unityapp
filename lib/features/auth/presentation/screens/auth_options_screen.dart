import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/auth_ambient_background.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../utils/linkedin_auth_helper.dart';
import '../utils/social_auth_helper.dart';
import '../widgets/auth_options/auth_legal_footer.dart';
import '../widgets/auth_options/social_auth_button.dart';

class AuthOptionsScreen extends StatefulWidget {
  const AuthOptionsScreen({super.key});

  @override
  State<AuthOptionsScreen> createState() => _AuthOptionsScreenState();
}

class _AuthOptionsScreenState extends State<AuthOptionsScreen> {
  bool _isGoogleLoading = false;
  bool _isFacebookLoading = false;
  bool _isLinkedInLoading = false;
  bool _isAppleLoading = false;

  bool get _isAnyLoading =>
      _isGoogleLoading ||
      _isFacebookLoading ||
      _isLinkedInLoading ||
      _isAppleLoading;

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);
    final result = await SocialAuthHelper.signInWithGoogle(context);
    if (!mounted) return;
    setState(() => _isGoogleLoading = false);
    await SocialAuthHelper.completeSocialSignIn(
      context,
      result,
      fallbackError: 'Google authentication failed.',
    );
  }

  Future<void> _handleFacebookSignIn() async {
    setState(() => _isFacebookLoading = true);
    final result = await SocialAuthHelper.signInWithFacebook(context);
    if (!mounted) return;
    setState(() => _isFacebookLoading = false);
    await SocialAuthHelper.completeSocialSignIn(
      context,
      result,
      fallbackError: 'Facebook authentication failed.',
    );
  }

  Future<void> _handleAppleSignIn() async {
    setState(() => _isAppleLoading = true);
    final result = await SocialAuthHelper.signInWithApple(context);
    if (!mounted) return;
    setState(() => _isAppleLoading = false);
    await SocialAuthHelper.completeSocialSignIn(
      context,
      result,
      fallbackError: 'Apple authentication failed.',
    );
  }

  void _handleLinkedInSignIn() {
    LinkedInAuthHelper.start(
      context: context,
      onStartLoading: () {
        if (mounted) setState(() => _isLinkedInLoading = true);
      },
      onStopLoading: () {
        if (mounted) setState(() => _isLinkedInLoading = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;

    return Scaffold(
      body: AuthAmbientBackground(
        child: SafeArea(
          child: ResponsiveContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                            color: iconColor,
                          ),
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Image.asset(
                      'assets/logo/logo-full.png',
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      "Let's get you started",
                      style: AppTypography.displayLarge.copyWith(
                        fontSize: 28,
                        height: 1.25,
                        color: isDark
                            ? AppColor.darkTextPrimary
                            : AppColor.lightTextPrimary,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const Spacer(),

                  // 1. Apple (HIG prominent contrast)
                  SocialAuthButton(
                    label: 'Continue with Apple',
                    backgroundColor: isDark ? Colors.white : Colors.black,
                    textColor: isDark ? Colors.black : Colors.white,
                    border: BorderSide.none,
                    icon: SvgPicture.asset(
                      'assets/icons-svg/apple_logo.svg',
                      width: 22,
                      height: 22,
                      colorFilter: ColorFilter.mode(
                        isDark ? Colors.black : Colors.white,
                        BlendMode.srcIn,
                      ),
                    ),
                    isLoading: _isAppleLoading,
                    onPressed: _isAnyLoading ? null : _handleAppleSignIn,
                  ),
                  const SizedBox(height: 12),

                  // 2. Google
                  SocialAuthButton(
                    label: 'Continue with Google',
                    icon: SvgPicture.asset(
                      'assets/icons-svg/google_logo.svg',
                      width: 22,
                      height: 22,
                    ),
                    isLoading: _isGoogleLoading,
                    onPressed: _isAnyLoading ? null : _handleGoogleSignIn,
                  ),
                  const SizedBox(height: 12),

                  // 3. Facebook
                  // SocialAuthButton(
                  //   label: 'Continue with Facebook',
                  //   icon: SvgPicture.asset(
                  //     'assets/icons-svg/facebook_logo.svg',
                  //     width: 24,
                  //     height: 24,
                  //   ),
                  //   isLoading: _isFacebookLoading,
                  //   onPressed: _isAnyLoading ? null : _handleFacebookSignIn,
                  // ),
                  const SizedBox(height: 12),

                  // 4. LinkedIn
                  SocialAuthButton(
                    label: 'Continue with LinkedIn',
                    icon: SvgPicture.asset(
                      'assets/icons-svg/linkedin_logo.svg',
                      width: 22,
                      height: 22,
                    ),
                    isLoading: _isLinkedInLoading,
                    onPressed: _isAnyLoading ? null : _handleLinkedInSignIn,
                  ),
                  const SizedBox(height: 12),

                  // 5. Email
                  SocialAuthButton(
                    label: 'Continue with email',
                    icon: Icon(
                      Icons.mail_outline_rounded,
                      size: 23,
                      color: isDark ? Colors.white70 : AppColor.primaryBlue,
                    ),
                    onPressed: _isAnyLoading
                        ? null
                        : () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.manualRegistration),
                  ),
                  const SizedBox(height: 24),

                  // Existing Account link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: AppTypography.bodyLarge.copyWith(
                          fontSize: 15,
                          color: isDark
                              ? AppColor.darkTextSecondary
                              : AppColor.lightTextSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      PressableScale(
                        onPressed: () =>
                            Navigator.of(context).pushNamed(AppRoutes.login),
                        child: Text(
                          'Log In',
                          style: AppTypography.bodyLarge.copyWith(
                            fontSize: 15,
                            color: AppColor.primaryBlue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const AuthLegalFooter(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
