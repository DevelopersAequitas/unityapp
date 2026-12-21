import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../models/home_widget_option.dart';
import 'home_widget_preview.dart';

/// One widget: a picture of it, its name, what it does, and a big button that
/// adds it to the home screen.
class WidgetOptionCard extends StatelessWidget {
  final HomeWidgetOption option;
  final VoidCallback onAdd;

  const WidgetOptionCard({
    super.key,
    required this.option,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeWidgetPreview(id: option.id),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  option.title,
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  option.description,
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: onAdd,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(
                      Icons.add_to_home_screen,
                      size: 24,
                      color: AppColor.white,
                    ),
                    label: Text(
                      'Add',
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColor.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
