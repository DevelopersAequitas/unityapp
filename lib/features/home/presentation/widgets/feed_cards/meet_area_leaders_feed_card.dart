import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

class AreaLeaderItem {
  final String id;
  final String name;
  final String role;
  final String company;
  final String? category;
  final String? city;
  final String? photoUrl;

  const AreaLeaderItem({
    required this.id,
    required this.name,
    required this.role,
    required this.company,
    this.category,
    this.city,
    this.photoUrl,
  });
}

/// Wave 3 - Widget 12: Meet Your Area Leaders (`L1 Face Rail`)
/// Showcases regional council and chapter leadership to foster governance engagement and mentor connection.
class MeetAreaLeadersFeedCard extends StatelessWidget {
  final String regionName;
  final List<AreaLeaderItem> leaders;
  final VoidCallback? onContactCouncil;

  const MeetAreaLeadersFeedCard({
    super.key,
    required this.regionName,
    required this.leaders,
    this.onContactCouncil,
  });

  void _openChat(BuildContext context, AreaLeaderItem leader) {
    if (leader.id.isNotEmpty) {
      Navigator.pushNamed(
        context,
        AppRoutes.directChat,
        arguments: {
          'peerUserId': leader.id,
          'peerName': leader.name,
          'initialMessage':
              'Namaste ${leader.name}, reaching out to you as our ${leader.role} regarding chapter initiatives.',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (leaders.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    size: 18,
                    color: TimelineCardTheme.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'COMMUNITY LEADERSHIP',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      Text(
                        regionName,
                        style: TimelineCardTheme.titleMedium.copyWith(
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Your elected area council members driving member support, disputes & cross-city alliances.',
              style: TimelineCardTheme.captionStyle.copyWith(fontSize: 12),
            ),
          ),
          const SizedBox(height: 14),

          // Horizontal Leaders Rail
          SizedBox(
            height: 195,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: leaders.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final leader = leaders[index];
                final resolvedPhoto = leader.photoUrl != null
                    ? MediaUrlUtils.resolve(leader.photoUrl!)
                    : null;

                return GestureDetector(
                  onTap: leader.id.isNotEmpty
                      ? () => Navigator.pushNamed(
                            context,
                            AppRoutes.peerProfile,
                            arguments: leader.id,
                          )
                      : null,
                  child: Container(
                    width: 155,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: TimelineCardTheme.feedMist.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: TimelineCardTheme.feedMist),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Avatar
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: TimelineCardTheme.feedMist,
                          backgroundImage: resolvedPhoto != null
                              ? CachedNetworkImageProvider(resolvedPhoto)
                              : null,
                          child: resolvedPhoto == null
                              ? Text(
                                  leader.name.isNotEmpty
                                      ? leader.name[0].toUpperCase()
                                      : 'L',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: TimelineCardTheme.navy,
                                    fontSize: 17,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 8),

                        // Name
                        Text(
                          leader.name,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: TimelineCardTheme.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),

                        // Role Badge
                        Text(
                          leader.role,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: TimelineCardTheme.actionBlue,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 3),

                        // Company
                        if (leader.company.isNotEmpty)
                          Text(
                            leader.company,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              color: TimelineCardTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),

                        // Category
                        if (leader.category != null &&
                            leader.category!.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: TimelineCardTheme.mist,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                leader.category!.trim(),
                                style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: TimelineCardTheme.navy,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),

                        // City
                        if (leader.city != null &&
                            leader.city!.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              leader.city!.trim(),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                color: TimelineCardTheme.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
