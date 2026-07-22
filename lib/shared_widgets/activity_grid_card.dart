import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ActivityGridCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? assetIconPath;
  final bool locked;
  final int? badgeCount;

  const ActivityGridCard({
    super.key,
    required this.scaleFor,
    required this.icon,
    required this.title,
    required this.onTap,
    this.assetIconPath,
    this.locked = false,
    this.badgeCount,
  });

  @override
  Widget build(BuildContext context) {
    final containerColor = locked
        ? const Color.fromARGB(255, 255, 255, 255)
        : (assetIconPath != null
              ? Colors.transparent
              : const Color.fromARGB(255, 255, 255, 255));

    final iconColor = locked ? AppColor.textTertiary : AppColor.primary;
    final effectiveIcon = locked ? Icons.lock_outline_rounded : icon;
    final titleColor = locked ? AppColor.textSecondary : AppColor.secondary;

    final iconBoxSize = scaleFor(52);

    Widget iconBox = Container(
      width: iconBoxSize,
      height: iconBoxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(scaleFor(14)),
      ),
      child: locked
          ? Icon(
              Icons.lock_outline_rounded,
              color: AppColor.textTertiary,
              size: scaleFor(24),
            )
          : assetIconPath != null
          ? OverflowBox(
              maxWidth: iconBoxSize * 1.3,
              maxHeight: iconBoxSize * 1.3,
              child: Image.asset(assetIconPath!, fit: BoxFit.contain),
            )
          : Icon(effectiveIcon, color: iconColor, size: scaleFor(24)),
    );

    if (badgeCount != null && badgeCount! > 0) {
      iconBox = SizedBox(
        width: iconBoxSize,
        height: iconBoxSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            iconBox,
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                child: Text(
                  badgeCount! > 99 ? '99+' : '$badgeCount',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: scaleFor(10),
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(14)),
        splashColor: (locked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.1),
        highlightColor: (locked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.05),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: scaleFor(6)),
            iconBox,
            SizedBox(height: scaleFor(8)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: locked ? FontWeight.w400 : FontWeight.w500,
                  color: titleColor,
                  letterSpacing: -0.1,
                  fontSize: scaleFor(11.5),
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
