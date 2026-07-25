import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/core/constants/app_environment.dart';

class ProfileReferralSection extends StatelessWidget {
  final String? referralCode;
  final double Function(double) scaleFor;

  const ProfileReferralSection({
    super.key,
    required this.referralCode,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        _buildSectionHeader('Invite Friends', context),
        SizedBox(height: scaleFor(10)),
        // Card
        Container(
          padding: EdgeInsets.all(scaleFor(14)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(14)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(scaleFor(8)),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.share_outlined,
                      size: scaleFor(16),
                      color: AppColor.primary,
                    ),
                  ),
                  SizedBox(width: scaleFor(10)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invite Code',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textHeading,
                            fontWeight: FontWeight.w700,
                            fontSize: scaleFor(13),
                          ),
                        ),
                        Text(
                          'Invite peers, grow together',
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColor.textSecondary,
                            fontSize: scaleFor(11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: scaleFor(12)),
              // Code row
              Row(
                children: [
                  // Code box
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: scaleFor(12),
                        vertical: scaleFor(11),
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.backgroundSecondary,
                        borderRadius: BorderRadius.circular(scaleFor(10)),
                        border: Border.all(color: AppColor.borderLight),
                      ),
                      child: referralCode == null
                          ? Row(
                              children: [
                                SizedBox(
                                  width: scaleFor(14),
                                  height: scaleFor(14),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColor.primary,
                                  ),
                                ),
                                SizedBox(width: scaleFor(10)),
                                Text(
                                  'Fetching...',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColor.textSecondary,
                                    fontSize: scaleFor(12),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Icon(
                                  Icons.confirmation_number_outlined,
                                  size: scaleFor(15),
                                  color: AppColor.primary,
                                ),
                                SizedBox(width: scaleFor(8)),
                                Text(
                                  referralCode!,
                                  style: AppTypography.titleSmall.copyWith(
                                    color: AppColor.textHeading,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                    fontSize: scaleFor(14),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  SizedBox(width: scaleFor(8)),
                  // Copy button
                  _buildIconBtn(Icons.copy_outlined, context, () {
                    if (referralCode != null) {
                      Clipboard.setData(ClipboardData(text: referralCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invite code copied!')),
                      );
                    }
                  }),
                  SizedBox(width: scaleFor(8)),
                  // Share button
                  _buildIconBtn(Icons.share_outlined, context, () {
                    if (referralCode != null) {
                      SharePlus.instance.share(
                        ShareParams(
                          text:
                              "Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.\n\nIt's World's first AI-powered Community of Collaboration.\nJoin me inside. Use my personal invite link:\nhttps://${AppEnvironment.appDomain}/register?ref=$referralCode\nSee you there",
                        ),
                      );
                    }
                  }),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIconBtn(
    IconData icon,
    BuildContext context,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(10)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(10)),
          decoration: BoxDecoration(
            color: AppColor.backgroundSecondary,
            borderRadius: BorderRadius.circular(scaleFor(10)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Icon(icon, size: scaleFor(18), color: AppColor.textSecondary),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title.toUpperCase(),
          style: AppTypography.caption.copyWith(
            color: AppColor.textTertiary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const MyNetworkScreen(),
              ),
            );
          },
          child: Row(
            children: [
              Text(
                'Community Rewards',
                style: TextStyle(
                  color: AppColor.primary,
                  fontSize: scaleFor(12),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: scaleFor(16),
                color: AppColor.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
