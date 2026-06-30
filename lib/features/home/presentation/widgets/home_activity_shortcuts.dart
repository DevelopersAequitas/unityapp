import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';

class HomeActivityShortcuts extends StatelessWidget {
  const HomeActivityShortcuts({super.key});

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      _ShortcutItem(
        icon: Icons.people_outline_rounded,
        title: 'P2P Meeting',
        color: AppColor.primary,
        screen: const P2PMeetingsScreen(),
      ),
      _ShortcutItem(
        icon: Icons.person_add_outlined,
        title: 'Referral',
        color: AppColor.primary,
        screen: const ReferralsScreen(),
      ),
      _ShortcutItem(
        icon: Icons.business_center_outlined,
        title: 'Business Deal',
        color: AppColor.primary,
        screen: const BusinessDealsScreen(),
      ),
      _ShortcutItem(
        icon: Icons.calendar_month_outlined,
        title: 'Events',
        color: AppColor.primary,
        screen: const EventsScreen(),
      ),
      _ShortcutItem(
        icon: Icons.campaign_outlined,
        title: 'Post an Ask',
        color: AppColor.primary,
        screen: const MyRequirementsScreen(),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: shortcuts.map((item) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.white,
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
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 1),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: item.color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.icon,
                              color: item.color,
                              size: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.title,
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 9,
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

  const _ShortcutItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.screen,
  });
}
