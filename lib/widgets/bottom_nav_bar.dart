import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:unity/services/app_config_service.dart';

class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final int? requestsCount;
  final int? alertsCount;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.requestsCount,
    this.alertsCount,
  });

  @override
  State<BottomNavBar> createState() => _BottomNavBarState();
}

class _BottomNavBarState extends State<BottomNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _centerButtonController;
  late final Animation<double> _centerScale;
  late final Animation<double> _centerRotation;

  @override
  void initState() {
    super.initState();
    _centerButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _centerScale = Tween<double>(begin: 0.92, end: 1.06).animate(
      CurvedAnimation(parent: _centerButtonController, curve: Curves.easeInOut),
    );

    _centerRotation = Tween<double>(begin: -0.04, end: 0.04).animate(
      CurvedAnimation(parent: _centerButtonController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _centerButtonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppConfigService.instance,
      builder: (context, _) {
        final double barHeight = 50.0;
        final double iconSize = 22.0;
        final Color activeColor = AppColor.buttonbackgroundcolor;
        final Color inactiveColor = Colors.grey.shade600;

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: barHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      if (AppConfigService.instance.isFeatureEnabled('community_feed'))
                        _buildNavItem(
                          activeIcon: Iconsax.home_25,
                          inactiveIcon: Iconsax.home_2,
                          label: AppConfigService.instance.translate(
                            'home_tab',
                            AppConfigService.instance.getIconConfig('bottom_navigation', 'bottom_nav_home')?['icon_name']?.toString() ?? 'Home',
                          ),
                          index: 0,
                          isActive: widget.currentIndex == 0,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          iconSize: iconSize,
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('peers'))
                        _buildNavItem(
                          activeIcon: Iconsax.people5,
                          inactiveIcon: Iconsax.people,
                          label: AppConfigService.instance.translate(
                            'my_peers_tab',
                            AppConfigService.instance.getIconConfig('bottom_navigation', 'bottom_nav_my_peers')?['icon_name']?.toString() ??
                                (AppEnvironment.product == Product.fampreneur ? 'My Network' : 'My Peers'),
                          ),
                          index: 1,
                          isActive: widget.currentIndex == 1,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          iconSize: iconSize,
                          badgeCount: widget.requestsCount,
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('impact_score'))
                        const Spacer(), // Space for center button
                      if (AppConfigService.instance.isFeatureEnabled('circles'))
                        _buildNavItem(
                          iconWidget: SvgPicture.asset(
                            'assets/circlelogo.svg',
                            width: iconSize,
                            height: iconSize,
                            colorFilter: ColorFilter.mode(
                              widget.currentIndex == 3
                                  ? activeColor
                                  : inactiveColor,
                              BlendMode.srcIn,
                            ),
                          ),
                          label: AppConfigService.instance.translate(
                            'my_circle_tab',
                            AppConfigService.instance.getIconConfig('bottom_navigation', 'bottom_nav_circles')?['icon_name']?.toString() ??
                                (AppEnvironment.product == Product.fampreneur ? 'My Circle' : 'My Circles'),
                          ),
                          index: 3,
                          isActive: widget.currentIndex == 3,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          iconSize: iconSize,
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('highlights'))
                        _buildNavItem(
                          activeIcon: Iconsax.magic_star5,
                          inactiveIcon: Iconsax.magic_star,
                          label: AppConfigService.instance.translate(
                            'highlights_tab',
                            AppConfigService.instance.getIconConfig('bottom_navigation', 'bottom_nav_highlights')?['icon_name']?.toString() ?? 'Highlights',
                          ),
                          index: 4,
                          isActive: widget.currentIndex == 4,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          iconSize: iconSize,
                          badgeCount: widget.alertsCount,
                        ),
                    ],
                  ),

                  // Animated "Impact" Center Button
                  if (AppConfigService.instance.isFeatureEnabled('impact_score'))
                    Positioned(
                      top: -20.0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => widget.onTap(2),
                            child: ScaleTransition(
                              scale: _centerScale,
                              child: RotationTransition(
                                turns: _centerRotation,
                                child: Container(
                                  width: 54.0,
                                  height: 54.0,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.15),
                                        blurRadius: 15,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      AppAssets.collaborationImage,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            AppConfigService.instance.translate(
                              'impact_tab',
                              AppConfigService.instance
                                      .getIconConfig(
                                        'bottom_navigation',
                                        'bottom_nav_impact',
                                      )?['icon_name']
                                      ?.toString() ??
                                  'Impact',
                            ),
                            style: AppTypography.labelSmall.copyWith(
                              color: widget.currentIndex == 2
                                  ? activeColor
                                  : inactiveColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    IconData? activeIcon,
    IconData? inactiveIcon,
    Widget? iconWidget,
    required String label,
    required int index,
    required bool isActive,
    required Color activeColor,
    required Color inactiveColor,
    required double iconSize,
    int? badgeCount,
  }) {
    return Expanded(
      child: InkWell(
        onTap: () => widget.onTap(index),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                iconWidget ??
                    Icon(
                      isActive ? activeIcon : inactiveIcon,
                      color: isActive ? activeColor : inactiveColor,
                      size: iconSize,
                    ),
                if (badgeCount != null && badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : badgeCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 0.5),
            Text(
              label,
              style: TextStyle(
                color: isActive ? activeColor : inactiveColor,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12.0,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
          ],
        ),
      ),
    );
  }
}
