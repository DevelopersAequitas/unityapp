import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_templates_cubit.dart';
import '../templates/planner_template.dart';
import '../utils/planner_palette.dart';
import 'planner_template_actions.dart';
import 'planner_template_chip.dart';

/// The admin panel's suggestions for one section, under a thin line: tasks on
/// Tasks, notes on Notes, and so on. One tap opens that section's own form
/// already filled in. It is the end of a list, and sits under the message on
/// an empty one. With no suggestions it takes no room.
class PlannerTemplateSuggestions extends StatelessWidget {
  final PlannerTemplateKind kind;

  const PlannerTemplateSuggestions({super.key, required this.kind});

  static String _name(PlannerTemplateKind kind) => switch (kind) {
    PlannerTemplateKind.task => 'tasks',
    PlannerTemplateKind.note => 'notes',
    PlannerTemplateKind.milestone => 'milestones',
    PlannerTemplateKind.goal => 'goals',
  };

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerTemplatesCubit, PlannerTemplatesState>(
      builder: (context, state) {
        final templates = state.of(kind);
        if (templates.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Divider(height: 1, color: p.border),
              const SizedBox(height: 16),
              Text(
                'Suggested ${_name(kind)}',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in templates)
                    PlannerTemplateChip(
                      template: t,
                      onTap: () => PlannerTemplateActions.open(context, t),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
