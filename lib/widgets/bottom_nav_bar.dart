import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:sizer/sizer.dart';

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
    // Responsive dimensions using Sizer
    final double barHeight = 8.5.h;
    final double iconSize = 15.sp;
    final double fontSize = 8.sp;
    final double centerButtonSize = 5.5.h;
    final double horizontalPadding = 4.w;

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
                ),
              ),
              SizedBox(width: 1.w),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.people,
                  label: 'My Peers',
                  index: 1,
                  iconSize: iconSize,
                  fontSize: fontSize,
                ),
              ),
              SizedBox(width: 2.w),
              _buildCenterButton(
                centerButtonSize: centerButtonSize,
              ),
              SizedBox(width: 2.w),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.circle,
                  label: 'My Circles',
                  index: 3,
                  iconSize: iconSize,
                  fontSize: fontSize,
                ),
              ),
              SizedBox(width: 1.w),
              Expanded(
                child: _buildNavItem(
                  icon: Icons.person,
                  label: 'Profile',
                  index: 4,
                  iconSize: iconSize,
                  fontSize: fontSize,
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
  }) {
    final isActive = currentIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(1.5.h),
        splashColor: AppColor.buttonbackgroundcolor.withOpacity(0.1),
        highlightColor: AppColor.buttonbackgroundcolor.withOpacity(0.05),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: 1.h,
            horizontal: 1.w,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? Colors.grey.shade100
                : Colors.transparent,
            borderRadius: BorderRadius.circular(1.5.h),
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
              SizedBox(height: 0.5.h),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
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

  Widget _buildCenterButton({
    required double centerButtonSize,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 1.h),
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
                  blurRadius: 1.5.h,
                  offset: Offset(0, 0.5.h),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 0.8.h,
                  offset: Offset(0, 0.25.h),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Icon(
              Icons.add,
              color: AppColor.buttonbackgroundcolor,
              size: 28.sp,
            ),
          ),
        ),
      ),
    );
  }
}

