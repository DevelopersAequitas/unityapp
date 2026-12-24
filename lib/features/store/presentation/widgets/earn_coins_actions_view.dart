import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/feature_svg_icon.dart';

class EarnCoinsActionsView extends StatelessWidget {
  const EarnCoinsActionsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPri = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSec = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    final cardBg = isDark
        ? AppColor.darkSurfaceSubtle
        : AppColor.lightSurfaceSubtle;

    final actions = [
      (
        Icons.person_add_alt_1_rounded,
        'referral_2d',
        'Refer a Peer',
        'Invite peers & earn coins',
        AppRoutes.referrals,
        const Color(0xFF10B981),
        '+Coins',
      ),
      (
        Icons.help_outline_rounded,
        'get_help_2d',
        'Peer Asks & Needs',
        'Respond to asks & earn rewards',
        AppRoutes.openAsks,
        const Color(0xFFEA580C),
        '+Coins',
      ),
      (
        Icons.business_center_outlined,
        'business_deal_2d',
        'Business Deals',
        'Share deals & earn coins',
        AppRoutes.businessDeals,
        const Color(0xFF0284C7),
        '+Coins',
      ),
      (
        Icons.handshake_outlined,
        'p2p_meeting_2d',
        'P2P Meetings',
        'Network with fellow members',
        AppRoutes.p2pMeetings,
        const Color(0xFF3B82F6),
        '+Coins',
      ),
      (
        Icons.rate_review_outlined,
        'testimonial_2d',
        'Post a Testimonial',
        'Appreciate your peers',
        AppRoutes.testimonials,
        const Color(0xFF8B5CF6),
        '+Coins',
      ),
      (
        Icons.stars_rounded,
        'coins_stack_2d',
        'Claim Your Coins',
        'Claim activity rewards & milestones',
        AppRoutes.claimCoins,
        const Color(0xFFD97706),
        'Claim',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.bolt_rounded, size: 15, color: Color(0xFFD97706)),
            const SizedBox(width: 5),
            Text(
              'Ways to Earn Unity Coins',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textPri,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 215),
          child: Scrollbar(
            thumbVisibility: true,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(right: 4),
              child: Column(
                children: actions.map((act) {
                  final icon = act.$1;
                  final assetName = act.$2;
                  final title = act.$3;
                  final sub = act.$4;
                  final route = act.$5;
                  final color = act.$6;
                  final badge = act.$7;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).pop();
                        Navigator.of(context).pushNamed(route);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: FeatureSvgIcon(
                                assetName: assetName,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: textPri,
                                    ),
                                  ),
                                  Text(
                                    sub,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: textSec,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                badge,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: textSec,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
