import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../templates/planner_template.dart';
import '../utils/planner_palette.dart';
import '../utils/planner_template_icons.dart';

/// A template as one slim pill: icon and short name on a single line.
class PlannerTemplateChip extends StatelessWidget {
  final PlannerTemplate template;
  final VoidCallback onTap;

  const PlannerTemplateChip({
    super.key,
    required this.template,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Semantics(
      button: true,
      label: template.title,
      child: Material(
        color: p.surface,
        shape: StadiumBorder(side: BorderSide(color: p.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PlannerTemplateIcons.of(template.iconKey),
                  size: 20,
                  color: p.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  template.shortTitle,
                  maxLines: 1,
                  style: AppTypography.bodySmall.copyWith(color: p.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
