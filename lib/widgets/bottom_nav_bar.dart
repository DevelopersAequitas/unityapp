import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final size = mediaQuery.size;
    final width = size.width;
    final isSmallScreen = width < 360;
    final isTablet = width >= 600;
    final isLargeTablet = width >= 900;

    // Responsive scaling function
    double scaleFor(double base) {
      if (isSmallScreen) {
        return base * 0.9;
      } else if (isLargeTablet) {
        return base * 1.2;
      } else if (isTablet) {
        return base * 1.1;
      }
      return base;
    }

    // Responsive dimensions
    final double barHeight = scaleFor(70);
    final double iconSize = scaleFor(24);
    final double fontSize = scaleFor(11);
    final double centerButtonSize = scaleFor(56);
    final double horizontalPadding = scaleFor(16);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
            spreadRadius: 0,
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
                  icon: Icons.home,
                  label: 'Home',
                  index: 0,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  scaleFor: scaleFor,
                ),
              ),
              SizedBox(width: scaleFor(4)),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.people,
                  label: 'My Peers',
                  index: 1,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  scaleFor: scaleFor,
                ),
              ),
              SizedBox(width: scaleFor(8)),
              _buildCenterButton(
                centerButtonSize: centerButtonSize,
                scaleFor: scaleFor,
              ),
              SizedBox(width: scaleFor(8)),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.dashboard,
                  label: 'My Activity',
                  index: 3,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  scaleFor: scaleFor,
                ),
              ),
              SizedBox(width: scaleFor(4)),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.person,
                  label: 'Profile',
                  index: 4,
                  iconSize: iconSize,
                  fontSize: fontSize,
                  scaleFor: scaleFor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    required double iconSize,
    required double fontSize,
    required double Function(double) scaleFor,
  }) {
    final isActive = currentIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(scaleFor(12)),
        splashColor: AppColor.buttonbackgroundcolor.withOpacity(0.1),
        highlightColor: AppColor.buttonbackgroundcolor.withOpacity(0.05),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: scaleFor(8),
            horizontal: scaleFor(4),
          ),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.grey.shade100
                : Colors.transparent,
            borderRadius: BorderRadius.circular(scaleFor(12)),
          ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: isActive
                      ? AppColor.buttonbackgroundcolor
                      : Colors.grey.shade600,
                  size: iconSize,
                ),
                SizedBox(height: scaleFor(4)),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? AppColor.buttonbackgroundcolor
                        : Colors.grey.shade600,
                    letterSpacing: 0.2,
                    height: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        )
    );
  }

  Widget _buildCenterButton({
    required double centerButtonSize,
    required double Function(double) scaleFor,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: scaleFor(8)),
      child: Material(
        color: Colors.transparent,
        elevation: 0,
        child: InkWell(
          onTap: () => onTap(2),
          borderRadius: BorderRadius.circular(centerButtonSize / 2),
          splashColor: AppColor.buttonbackgroundcolor.withOpacity(0.2),
          highlightColor: AppColor.buttonbackgroundcolor.withOpacity(0.1),
          child: Container(
            width: centerButtonSize,
            height: centerButtonSize,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: scaleFor(12),
                  offset: Offset(0, scaleFor(4)),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: scaleFor(6),
                  offset: Offset(0, scaleFor(2)),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Icon(
              Icons.add,
              color: AppColor.buttonbackgroundcolor,
              size: scaleFor(28),
            ),
          ),
        ),
      ),
    );
  }
}

