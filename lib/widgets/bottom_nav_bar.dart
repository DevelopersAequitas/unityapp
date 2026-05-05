import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:sizer/sizer.dart';

class BottomNavBar extends StatefulWidget {
  final int currentIndex;
  final Function(int) onTap;
  final int? requestsCount; // Add badge count for My Peers
  final int? meetingRequestsCount; // Add badge count for Meetings

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.requestsCount,
    this.meetingRequestsCount,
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
    // Responsive dimensions using Sizer
    final double barHeight = 9.2.h;
    final double iconSize = 15.sp;
    final double centerButtonSize = 5.5.h;
    final double horizontalPadding = 4.w;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(
              color: Colors.black.withValues(alpha: 0.05),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Container(
            height: barHeight,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: _buildNavItem(
                    activeIcon: Iconsax.home_25,
                    inactiveIcon: Iconsax.home_2,
                    label: 'Home',
                    index: 0,
                    iconSize: iconSize,
                  ),
                ),
                SizedBox(width: 1.w),
                Expanded(
                  child: _buildNavItem(
                    activeIcon: Iconsax.people5,
                    inactiveIcon: Iconsax.people,
                    label: 'My Peers',
                    index: 1,
                    iconSize: iconSize,
                    badgeCount: widget.requestsCount,
                  ),
                ),
                SizedBox(width: 2.w),
                _buildCenterButton(centerButtonSize: centerButtonSize),
                SizedBox(width: 2.w),
                Expanded(
                  child: _buildNavItem(
                    iconWidget: SvgPicture.asset(
                      'assets/circlelogo.svg',
                      width: iconSize,
                      height: iconSize,
                      colorFilter: ColorFilter.mode(
                        widget.currentIndex == 3
                            ? AppColor.buttonbackgroundcolor
                            : Colors.grey.shade600,
                        BlendMode.srcIn,
                      ),
                    ),
                    label: 'My Circle',
                    index: 3,
                    iconSize: iconSize,
                  ),
                ),
                SizedBox(width: 1.w),
                Expanded(
                  child: _buildNavItem(
                    activeIcon: Iconsax.magic_star5,
                    inactiveIcon: Iconsax.magic_star,
                    label: 'Highlight',
                    index: 4,
                    iconSize: iconSize,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    IconData? activeIcon,
    IconData? inactiveIcon,
    Widget? iconWidget,
    required String label,
    required int index,
    required double iconSize,
    int? badgeCount,
  }) {
    final isActive = widget.currentIndex == index;
    assert(
      (activeIcon == null && inactiveIcon == null) != (iconWidget == null),
      'Provide either activeIcon/inactiveIcon or iconWidget',
    );

    Widget iconElement =
        iconWidget ??
        Icon(
          isActive ? activeIcon : inactiveIcon,
          color: isActive
              ? AppColor.buttonbackgroundcolor
              : Colors.grey.shade600,
          size: iconSize,
        );

    // Add Badge if badgeCount exists
    if (badgeCount != null && badgeCount > 0) {
      iconElement = Stack(
        clipBehavior: Clip.none,
        children: [
          iconElement,
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                badgeCount > 99 ? '99+' : badgeCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => widget.onTap(index),
        borderRadius: BorderRadius.circular(1.5.h),
        splashColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.1),
        highlightColor: AppColor.buttonbackgroundcolor.withValues(alpha: 0.05),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 1.h, horizontal: 1.w),
          decoration: BoxDecoration(
            color: isActive ? Colors.grey.shade100 : Colors.transparent,
            borderRadius: BorderRadius.circular(1.5.h),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconElement,
              SizedBox(height: 0.5.h),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.bottomNavLabel.copyWith(
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? AppColor.buttonbackgroundcolor
                        : Colors.grey.shade600,
                    letterSpacing: 0.1,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterButton({required double centerButtonSize}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: EdgeInsets.only(bottom: 0.35.h),
          child: Material(
            color: Colors.transparent,
            elevation: 0,
            child: InkWell(
              onTap: () => widget.onTap(2),
              borderRadius: BorderRadius.circular(centerButtonSize / 2),
              splashColor: AppColor.buttonbackgroundcolor.withValues(
                alpha: 0.2,
              ),
              highlightColor: AppColor.buttonbackgroundcolor.withValues(
                alpha: 0.1,
              ),
              child: ScaleTransition(
                scale: _centerScale,
                child: RotationTransition(
                  turns: _centerRotation,
                  child: Container(
                    width: centerButtonSize,
                    height: centerButtonSize,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 1.5.h,
                          offset: Offset(0, 0.5.h),
                          spreadRadius: 0,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 0.8.h,
                          offset: Offset(0, 0.25.h),
                          spreadRadius: 0,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/colaboration.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text(
          'Impact',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTypography.bottomNavLabel.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColor.buttonbackgroundcolor,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}
