import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../bloc/planner_notes_bloc.dart';
import '../bloc/planner_notes_event.dart';
import '../bloc/planner_notes_state.dart';
import 'planner_note_tile.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

class PlannerNoteList extends StatelessWidget {
  final PlannerNotesState state;
  final ValueChanged<PlannerNoteEntity> onEdit;

  const PlannerNoteList({super.key, required this.state, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerNotesBloc>();
    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const PlannerNotesRequested(refresh: true));
        await bloc.stream.firstWhere((s) => !s.isRefreshing);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 200) {
            bloc.add(const PlannerNotesLoadMoreRequested());
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: state.notes.length + (state.isLoadingMore ? 1 : 0) + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final end = state.notes.length + (state.isLoadingMore ? 1 : 0);
            // After the last item: suggestions for this section.
            if (i == end) {
              return const PlannerTemplateSuggestions(
                kind: PlannerTemplateKind.note,
              );
            }
            if (i >= state.notes.length) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final note = state.notes[i];
            return PlannerNoteTile(note: note, onTap: () => onEdit(note));
          },
        ),
      ),
    );
  }
}
