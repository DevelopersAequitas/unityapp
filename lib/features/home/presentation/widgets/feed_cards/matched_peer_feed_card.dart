import 'package:flutter/material.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

import 'feed_peer_header.dart';

/// Timeline-style peer discovery card that keeps the same profile details as
/// the Peers list: name, business, designation, city, category and impact.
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
    final dividerColor = isDark ? AppColor.darkBorder : AppColor.lightBorder;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dividerColor, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColor.primaryBlue.withValues(alpha: 0.09),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.people_alt_outlined,
                      color: AppColor.primaryBlue,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Suggested peers',
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'People you may know',
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: dividerColor),
            ...suggestedPeers.asMap().entries.map((entry) {
              final index = entry.key;
              final peer = entry.value;
              return Column(
                children: [
                  FeedPeerHeader(peer: peer),
                  if (index < suggestedPeers.length - 1)
                    Divider(
                      height: 1,
                      indent: 14,
                      endIndent: 14,
                      color: dividerColor,
                    ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
