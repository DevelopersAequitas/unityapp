import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/circles/domain/entities/circle_entity.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class CircleJoinCard extends StatelessWidget {
  final CircleEntity circle;
  final bool isPending;
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final VoidCallback onJoin;
  final VoidCallback? onPendingTap;

  const CircleJoinCard({
    super.key,
    required this.circle,
    required this.isPending,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.onJoin,
    this.onPendingTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = scaleFor;
    final categoryName = circle.categories.isNotEmpty
        ? (circle.categories.first['category_name'] ??
           circle.categories.first['name'] ??
           '').toString()
        : '';

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: s(6),
      ),
      padding: EdgeInsets.all(s(14)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // ── Avatar ───────────────────────────────────────────────────
          _CircleAvatar(circle: circle, size: s(44)),
          SizedBox(width: s(12)),
          // ── Info ─────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  circle.name,
                  style: AppTypography.title.bold.copyWith(
                    color: AppColor.textHeading,
                    fontSize: s(14),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (circle.cityName.isNotEmpty ||
                    circle.tagline.isNotEmpty) ...[
                  SizedBox(height: s(3)),
                  Text(
                    circle.cityName.isNotEmpty
                        ? circle.cityName
                        : circle.tagline,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: s(12),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (categoryName.isNotEmpty) ...[
                  SizedBox(height: s(5)),
                  _IndustryChip(label: categoryName, scaleFor: s),
                ] else if (circle.industryTag.isNotEmpty) ...[
                  SizedBox(height: s(5)),
                  _IndustryChip(label: circle.industryTag, scaleFor: s),
                ],
              ],
            ),
          ),
          SizedBox(width: s(10)),
          // ── Action ───────────────────────────────────────────────────
          if (isPending)
            InkWell(
              onTap: onPendingTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: s(12), vertical: s(6)),
                decoration: BoxDecoration(
                  color: AppColor.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Pending',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColor.warning,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (onPendingTap != null) ...[
                      SizedBox(width: s(4)),
                      Icon(
                        Icons.keyboard_arrow_right_rounded,
                        size: s(12),
                        color: AppColor.warning,
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            PrimaryPillButton(
              label: 'Join',
              onPressed: onJoin,
              isAnimated: true,
              hasElevation: false,
              borderRadius: 10,
              padding: EdgeInsets.symmetric(horizontal: s(16), vertical: s(8)),
              textStyle: AppTypography.button.copyWith(
                fontSize: s(12),
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}

class _CircleAvatar extends StatelessWidget {
  final CircleEntity circle;
  final double size;

  const _CircleAvatar({required this.circle, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: circle.icon.startsWith('http')
            ? Image.network(
                circle.icon,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackIcon(),
              )
            : _fallbackIcon(),
      ),
    );
  }

  Widget _fallbackIcon() => Padding(
    padding: const EdgeInsets.all(8),
    child: Image.asset('assets/circlelogo.png', fit: BoxFit.contain),
  );
}

class _IndustryChip extends StatelessWidget {
  final String label;
  final double Function(double) scaleFor;

  const _IndustryChip({required this.label, required this.scaleFor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(8),
        vertical: scaleFor(3),
      ),
      decoration: BoxDecoration(
        color: AppColor.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.captionSmall.copyWith(
          color: AppColor.primary,
          fontWeight: FontWeight.w600,
          fontSize: scaleFor(10),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
