import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';

/// Holds the place of the header and contacts until they arrive.
class HelpSkeleton extends StatelessWidget {
  const HelpSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Widget block(double height) => Container(
      height: height,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.lightSurfaceSubtle,
        borderRadius: BorderRadius.circular(16),
      ),
    );
    return Semantics(
      label: 'Loading',
      child: Column(
        children: [block(88), const SizedBox(height: 24), block(240)],
      ),
    );
  }
}
