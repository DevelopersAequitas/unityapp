import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../../core/widgets/pg_genie_status_banner.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../bloc/planner_note_ai_events.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_state.dart';
import '../../bloc/planner_note_extras_events.dart';

/// "Summarize with PG Genie": optional, and only when the member taps it.
class PlannerNoteGenieCard extends StatelessWidget {
  const PlannerNoteGenieCard({super.key});

  static const _minChars = 40;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.aiTask != b.aiTask ||
          a.summary != b.summary ||
          a.body.trim().length >= _minChars !=
              b.body.trim().length >= _minChars,
      builder: (context, s) {
        if (s.aiTask == PlannerNoteAiTask.summarizing) {
          return const PgGenieStatusBanner(
            message: 'PG Genie is summarizing your note...',
          );
        }
        final summary = s.summary;
        final bloc = context.read<PlannerNoteEditorBloc>();
        if (summary != null) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.subtle,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.accent.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary,
                  style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () =>
                          bloc.add(const PlannerNoteSummaryDismissed()),
                      child: Text(
                        'Dismiss',
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          bloc.add(const PlannerNoteSummaryApplied()),
                      child: Text(
                        'Add to note',
                        style: AppTypography.bodyLarge.copyWith(
                          color: p.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }
        if (s.body.trim().length < _minChars) return const SizedBox.shrink();
        return Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              if (!OfflineGuard.check(context, actionName: 'use PG Genie')) {
                return;
              }
              bloc.add(const PlannerNoteSummarizeRequested());
            },
            style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
            icon: Icon(Icons.auto_awesome_outlined, size: 20, color: p.accent),
            label: Text(
              'Summarize with PG Genie',
              style: AppTypography.bodyLarge.copyWith(color: p.accent),
            ),
          ),
        );
      },
    );
  }
}
