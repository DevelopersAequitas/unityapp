import 'package:flutter/material.dart';
import 'package:unity/features/referrals/presentation/screens/referral_passed_form_screen.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ReferralReceivedFormScreen extends StatelessWidget {
  const ReferralReceivedFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(titleText: 'Acknowledge Referral'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColor.borderLight),
              ),
              child: Column(
                children: [
                  Icon(Icons.mark_email_read_outlined, size: 54, color: AppColor.buttonbackgroundcolor),
                  const SizedBox(height: 14),
                  Text(
                    'Referral Acknowledgment',
                    style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'All referrals passed to you appear under the Received tab in Referrals. You can update their progress, status, and turn them into closed deals anytime.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body.withColor(AppColor.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: PrimaryPillButton(
                label: 'Pass a Referral Instead',
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ReferralPassedFormScreen(),
                    ),
                  );
                },
                backgroundColor: AppColor.buttonbackgroundcolor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
