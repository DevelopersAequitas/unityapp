import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileViewsRow extends StatelessWidget {
  final double Function(double) scaleFor;
  final VoidCallback onTap;

  const ProfileViewsRow({
    super.key,
    required this.scaleFor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PROFILE VIEWS',
          style: AppTypography.caption.copyWith(
            color: AppColor.textTertiary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(scaleFor(16)),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(scaleFor(16)),
            child: Container(
              padding: EdgeInsets.all(scaleFor(16)),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(scaleFor(16)),
                border: Border.all(color: AppColor.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.primary.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(scaleFor(12)),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Iconsax.eye,
                      size: scaleFor(22),
                      color: AppColor.primary,
                    ),
                  ),
                  SizedBox(width: scaleFor(14)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Who Viewed My Profile',
                          style: TextStyle(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w700,
                            fontSize: scaleFor(15),
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: scaleFor(3)),
                        Text(
                          'See peers who recently visited your profile',
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: scaleFor(12.5),
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.all(scaleFor(6)),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF8FAFC),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: scaleFor(14),
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
