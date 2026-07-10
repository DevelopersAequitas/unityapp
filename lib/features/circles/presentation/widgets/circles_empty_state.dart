import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CirclesEmptyState extends StatelessWidget {
  final String title;
  final String subtext;
  final String buttonText;
  final IconData icon;
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final VoidCallback onTap;

  const CirclesEmptyState({
    super.key,
    required this.title,
    required this.subtext,
    required this.buttonText,
    required this.icon,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: scaleFor(64), color: Colors.grey.shade300),
                  SizedBox(height: scaleFor(16)),
                  Text(
                    title,
                    style: AppTypography.title.bold.withColor(
                      AppColor.textHeading,
                    ),
                  ),
                  SizedBox(height: scaleFor(8)),
                  Text(
                    subtext,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.withColor(
                      AppColor.textSecondary,
                    ),
                  ),
                  SizedBox(height: scaleFor(24)),
                  ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(buttonText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CirclesNoResultsState extends StatelessWidget {
  final double Function(double) scaleFor;

  const CirclesNoResultsState({super.key, required this.scaleFor});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: scaleFor(80),
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text('No circles found', style: AppTypography.h3),
                const SizedBox(height: 8),
                Text(
                  'Try different search terms',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
