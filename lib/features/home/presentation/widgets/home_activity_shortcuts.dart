import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/features/intro_videos/presentation/screens/intro_videos_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/features/home/presentation/screens/bookmarked_peers_screen.dart';

class HomeActivityShortcuts extends StatelessWidget {
  const HomeActivityShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final rawShortcuts = [
      _ShortcutItem(
        icon: Icons.people_rounded,
        title: 'P2P Meeting',
        color: AppColor.primary,
        screen: const P2PMeetingsScreen(),
        featureKey: 'p2p_meetings',
      ),
      _ShortcutItem(
        icon: Icons.person_add_rounded,
        title: 'Referral',
        color: AppColor.primary,
        screen: const ReferralsScreen(),
        featureKey: 'referrals',
      ),
      _ShortcutItem(
        icon: Icons.business_center_rounded,
        title: 'Business Deal',
        color: AppColor.primary,
        screen: const BusinessDealsScreen(),
        featureKey: 'business_deals',
      ),
      _ShortcutItem(
        icon: Icons.calendar_month_rounded,
        title: 'Events',
        color: AppColor.primary,
        screen: const EventsScreen(),
        featureKey: 'events',
      ),
      _ShortcutItem(
        icon: Icons.campaign_rounded,
        title: 'Post an Ask',
        color: AppColor.primary,
        screen: const MyRequirementsScreen(),
        featureKey: 'requirements',
      ),
      _ShortcutItem(
        icon: Icons.play_circle_outline_rounded,
        title: 'Intro Videos',
        color: AppColor.primary,
        screen: const IntroVideosScreen(),
        featureKey: 'intro_videos',
      ),
      _ShortcutItem(
        icon: Icons.bookmark_rounded,
        title: 'Bookmarks',
        color: AppColor.primary,
        screen: const BookmarkedPeersScreen(),
        featureKey: 'bookmarks',
      ),
    ];

    final shortcuts = rawShortcuts.where((item) {
      if (item.featureKey == null) return true;
      return AppConfigService.instance.isFeatureEnabled(item.featureKey!);
    }).toList();

    if (shortcuts.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Row(
        children: shortcuts.map((item) {
          final translatedTitle = AppConfigService.instance.translate(
            item.featureKey ?? item.title.toLowerCase().replaceAll(' ', '_'),
            item.title,
          );
          return SizedBox(
            width: 80,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => item.screen),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 1,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: item.color,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.icon, color: Colors.white, size: 22),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          translatedTitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColor.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ShortcutItem {
  final IconData icon;
  final String title;
  final Color color;
  final Widget screen;
  final String? featureKey;

  const _ShortcutItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.screen,
    this.featureKey,
  });
}
