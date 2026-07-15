import 'package:flutter/material.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/screen/auth_guard.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/auth_terms_conditions_widget.dart';

/// WelcomeScreen - Guest screen that redirects logged-in users to HomeScreen
///
/// This screen is wrapped with GuestGuard to ensure:
/// - If user is logged in → Redirects to HomeScreen
/// - If user is not logged in → Shows welcome screen
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GuestGuard(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: FractionallySizedBox(
                widthFactor: 0.90,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      constraints: const BoxConstraints(
                        maxHeight: 160,
                        maxWidth: 200,
                      ),
                      padding: const EdgeInsets.all(12),
                      alignment: Alignment.center,
                      child: Image.asset(
                        AppAssets.peersGlobalLogo,
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      AppConfigService.instance.translate('welcome_title', "Welcome to the world's first Community of Collaboration"),
                      textAlign: TextAlign.center,
                      style: AppTypography.headingLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColor.headingtext,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      AppConfigService.instance.translate('welcome_subtitle', "Peers Global builds ecosystems where collaboration, trust, and growth thrive"),
                      textAlign: TextAlign.center,
                      style: AppTypography.body.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.buttonbackgroundcolor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text("Login", style: AppTypography.button),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                          ), // PERFECT HEIGHT
                          side: const BorderSide(
                            color: AppColor.buttonbackgroundcolor,
                            width: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (context) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: Text(
                          "Register Now",
                          style: AppTypography.button.withColor(
                            AppColor.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                    const AuthTermsConditionsWidget(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
