import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../templates/planner_templates.dart';
import '../utils/planner_palette.dart';
import 'planner_template_actions.dart';
import 'planner_template_chip.dart';

/// Ready-made starting points for one section, under a thin line: tasks on
/// Tasks, notes on Notes, and so on. One tap opens that section's own form
/// already filled in. It is the end of a list, and sits under the message on
/// an empty one.
class PlannerTemplateSuggestions extends StatelessWidget {
  final PlannerTemplateKind kind;

  const PlannerTemplateSuggestions({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, color: p.border),
          const SizedBox(height: 16),
          Text(
            'Suggested ${PlannerTemplates.label(kind).toLowerCase()}',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in PlannerTemplates.of(kind))
                PlannerTemplateChip(
                  template: t,
                  onTap: () => PlannerTemplateActions.open(context, t),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
