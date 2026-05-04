import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/theme/typography/app_typography.dart';

class WelcomeCreativeFooter extends StatelessWidget {
  const WelcomeCreativeFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Core Line
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'Peers are partners in business\nand friends in life',
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontStyle: FontStyle.italic,
              fontSize: 11.sp,
              height: 1.4,
            ),
          ),
        ),
        // const SizedBox(height: 32),
        // // CTA
        // Text(
        //   'PEERS GLOBAL UNITY',
        //   style: AppTypography.label.copyWith(
        //     color: Colors.white.withValues(alpha: 0.6),
        //     fontWeight: FontWeight.w900,
        //     letterSpacing: 2,
        //     fontSize: 9.sp,
        //   ),
        // ),
      ],
    );
  }
}
