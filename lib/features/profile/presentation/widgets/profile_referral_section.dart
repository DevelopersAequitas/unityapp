import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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
    return Container(
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primary, AppColor.primary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(scaleFor(12)),
        // boxShadow: [
        //   BoxShadow(
        //     color: AppColor.primary.withValues(alpha: 0.3),
        //     blurRadius: 10,
        //     offset: const Offset(0, 4),
        //   ),
        // ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.share_outlined,
                size: scaleFor(20),
                color: Colors.white.withValues(alpha: 0.9),
              ),
              SizedBox(width: scaleFor(8)),
              Text(
                'Referral Code',
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: scaleFor(12)),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: scaleFor(16),
                    vertical: scaleFor(12),
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(scaleFor(12)),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: referralCode == null
                      ? Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: scaleFor(12)),
                            Text(
                              'Fetching...',
                              style: AppTypography.bodySmall.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          referralCode!,
                          style: AppTypography.titleSmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                ),
              ),
              SizedBox(width: scaleFor(12)),
              _buildIconButton(Icons.copy_outlined, () {
                if (referralCode != null) {
                  Clipboard.setData(ClipboardData(text: referralCode!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referral code copied!')),
                  );
                }
              }),
              SizedBox(width: scaleFor(12)),
              _buildIconButton(Icons.share_outlined, () {
                if (referralCode != null) {
                  SharePlus.instance.share(
                    ShareParams(
                      text: "Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.\n\nIt's World's first AI-powered Community of Collaboration.\nJoin me inside. Use my personal invite link:\nhttps://peersunity.com/register?ref=$referralCode\nSee you there",
                    ),
                  );
                }
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
      ),
      child: IconButton(
        icon: Icon(icon, size: scaleFor(20), color: Colors.white),
        onPressed: onTap,
        padding: EdgeInsets.all(scaleFor(8)),
        constraints: const BoxConstraints(),
      ),
    );
  }
}
