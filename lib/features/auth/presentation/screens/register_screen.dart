import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_event.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/features/auth/presentation/widgets/personal_info_step.dart';
import 'package:unity/features/auth/presentation/widgets/business_info_step.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/services/auth_storage.dart';

class RegisterScreen extends StatefulWidget {
  final String? referralCode;
  const RegisterScreen({super.key, this.referralCode});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  @override
  void initState() {
    super.initState();
    // Retain existing flavor or dev environment during registration in debug builds
    if (kDebugMode && AppEnvironment.flavor != Flavor.dev) {
      // In debug mode, preserve current flavor or allow dev testing
    }
    debugPrint(
      '[RegisterScreen] AppEnvironment.flavor is ${AppEnvironment.flavor.name} (${AppEnvironment.baseUrl})',
    );

    if (widget.referralCode != null && widget.referralCode!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<RegisterBloc>().add(
            InitializeReferralCode(widget.referralCode!),
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<RegisterBloc, RegisterState>(
      listener: (context, state) {
        if (state.status == RegisterStatus.success) {
          final isReviewRequiredApp =
              AppEnvironment.product == Product.greenpreneur ||
              AppEnvironment.product == Product.fampreneur;

          if (isReviewRequiredApp) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Row(
                  children: [
                    Icon(Icons.mark_email_read_rounded, color: AppColor.primary, size: 28),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Account Under Review',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                  ],
                ),
                content: const Text(
                  'Your registration has been submitted successfully.\n\nYour account is currently under review by our administration team. Once approved, you will receive a confirmation email, after which you can log in with your credentials.',
                  style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF374151)),
                ),
                actions: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    onPressed: () async {
                      await AuthStorage().clearToken();
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (route) => false,
                        );
                      }
                    },
                    child: const Text(
                      'Back to Login',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
          } else {
            // Peers Global Unity flow
            AppSnackBar.showSuccess(context, 'Registration successful!');
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const MainLayoutScreen()),
              (route) => false,
            );
          }
        } else if (state.status == RegisterStatus.error) {
          AppSnackBar.showError(
            context,
            state.errorMessage ?? 'Registration failed',
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        resizeToAvoidBottomInset: true,
        appBar: SharedAppBar(
          title: BlocBuilder<RegisterBloc, RegisterState>(
            builder: (context, state) {
              return Text(
                state.currentStep == 0 ? 'Personal Info' : 'Business Info',
                style: AppTypography.headingMedium,
              );
            },
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStepIndicator(),
                const SizedBox(height: 32),
                BlocBuilder<RegisterBloc, RegisterState>(
                  buildWhen: (previous, current) =>
                      previous.currentStep != current.currentStep,
                  builder: (context, state) {
                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: state.currentStep == 0
                          ? const PersonalInfoStep(key: ValueKey('step0'))
                          : const BusinessInfoStep(key: ValueKey('step1')),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return BlocBuilder<RegisterBloc, RegisterState>(
      builder: (context, state) {
        return Row(
          children: [
            _buildStepCircle(0, state.currentStep >= 0),
            _buildStepLine(state.currentStep >= 1),
            _buildStepCircle(1, state.currentStep >= 1),
          ],
        );
      },
    );
  }

  Widget _buildStepCircle(int step, bool isActive) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isActive ? AppColor.buttonbackgroundcolor : Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          '${step + 1}',
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey.shade600,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildStepLine(bool isActive) {
    return Expanded(
      child: Container(
        height: 2,
        color: isActive ? AppColor.buttonbackgroundcolor : Colors.grey.shade300,
      ),
    );
  }
}
