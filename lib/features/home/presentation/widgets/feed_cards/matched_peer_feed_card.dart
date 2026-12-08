import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';
import 'package:unity_app/features/peers/presentation/widgets/peer_card.dart';

/// A single Suggested Peers container with up to five real peer rows.
/// Peer rows reuse the Peers tab card content and open that peer's profile.
class MatchedPeerFeedCard extends StatelessWidget {
  final List<PeerEntity> peers;

  const MatchedPeerFeedCard({super.key, required this.peers});

  @override
  Widget build(BuildContext context) {
    final suggestedPeers = peers.take(5).toList(growable: false);
    if (suggestedPeers.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final secondaryColor = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.035),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 3,
              width: double.infinity,
              decoration: const BoxDecoration(gradient: AppColor.brandGradient),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColor.secondaryBlue,
                        size: 19,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Suggested Peers',
                          style: AppTypography.titleSmall.copyWith(
                            color: titleColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...suggestedPeers.asMap().entries.map((entry) {
                    final index = entry.key;
                    return Column(
                      children: [
                        PeerCard(
                          peer: entry.value,
                          isCurrentUser: false,
                          onBookmark: () {},
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.peerProfile,
                            arguments: entry.value.id,
                          ),
                          showBorder: false,
                          showActions: false,
                          margin: EdgeInsets.zero,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        if (index < suggestedPeers.length - 1)
                          Divider(
                            height: 1,
                            color: isDark
                                ? AppColor.darkBorder
                                : AppColor.lightBorder,
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 2),
                  Text(
                    'People you may know in the community',
                    style: AppTypography.bodySmall.copyWith(
                      color: secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
