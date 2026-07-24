import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileCertificateRow extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;
  final VoidCallback onTap;

  const ProfileCertificateRow({
    super.key,
    required this.profile,
    required this.scaleFor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verification & Certificate'.toUpperCase(),
          style: AppTypography.caption.copyWith(
            color: AppColor.textTertiary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(scaleFor(14)),
          child: Container(
            padding: EdgeInsets.all(scaleFor(14)),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scaleFor(14)),
              border: Border.all(color: AppColor.borderLight),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(scaleFor(10)),
                  decoration: BoxDecoration(
                    color: AppColor.infoLight.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.workspace_premium_outlined,
                    size: scaleFor(20),
                    color: AppColor.info,
                  ),
                ),
                SizedBox(width: scaleFor(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Global Peer Certificate',
                              style: TextStyle(
                                color: AppColor.textHeading,
                                fontWeight: FontWeight.w600,
                                fontSize: scaleFor(14),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (profile.isVerifiedPeer) ...[
                            SizedBox(width: scaleFor(6)),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: scaleFor(6),
                                vertical: scaleFor(1.5),
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.infoLight,
                                borderRadius: BorderRadius.circular(scaleFor(4)),
                              ),
                              child: Text(
                                'VERIFIED',
                                style: TextStyle(
                                  color: AppColor.info,
                                  fontSize: scaleFor(7.5),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: scaleFor(2)),
                      Text(
                        profile.isVerifiedPeer
                            ? 'See and share your official certificate'
                            : 'Verify your profile and unlock your certificate',
                        style: TextStyle(
                          color: AppColor.textSecondary,
                          fontSize: scaleFor(11.5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: scaleFor(20),
                  color: AppColor.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
