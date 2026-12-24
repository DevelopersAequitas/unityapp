import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';

/// The rounded square at the top of a card.
class HomeConnectIcon extends StatelessWidget {
  final Color background;
  final Widget child;

  const HomeConnectIcon({
    super.key,
    required this.background,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: child,
  );
}

/// A short status, such as Live or Invited.
class HomeConnectTag extends StatelessWidget {
  final String label;
  final Color background;
  final Color foreground;

  const HomeConnectTag({
    super.key,
    required this.label,
    required this.background,
    this.foreground = AppColor.white,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      label,
      style: AppTypography.labelMedium.copyWith(color: foreground),
    ),
  );
}

/// Shown while a card loads for the first time.
class HomeConnectPlaceholder extends StatelessWidget {
  const HomeConnectPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final block = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    Widget bar(double? width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: block,
        borderRadius: BorderRadius.circular(12),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: block),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(24, 24),
          const SizedBox(height: 8),
          bar(120, 16),
          const SizedBox(height: 8),
          bar(80, 12),
          const SizedBox(height: 12),
          const Spacer(),
          bar(double.infinity, 40),
        ],
      ),
    );
  }
}
