import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_bloc.dart';
import 'package:unity/features/auth/presentation/bloc/register_state.dart';
import 'package:unity/features/auth/presentation/widgets/personal_info_step.dart';
import 'package:unity/features/auth/presentation/widgets/business_info_step.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/main_layout_screen.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<RegisterBloc, RegisterState>(
      listener: (context, state) {
        if (state.status == RegisterStatus.success) {
          AppSnackBar.showSuccess(context, 'Registration successful!');
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const MainLayoutScreen()),
            (route) => false,
          );
        } else if (state.status == RegisterStatus.error) {
          AppSnackBar.showError(context, state.errorMessage ?? 'Registration failed');
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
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
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStepIndicator(),
                const SizedBox(height: 32),
                BlocBuilder<RegisterBloc, RegisterState>(
                  buildWhen: (previous, current) => previous.currentStep != current.currentStep,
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
