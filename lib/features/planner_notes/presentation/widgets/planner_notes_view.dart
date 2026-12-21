import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_compact_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/planner_note_page_entity.dart';
import '../bloc/planner_notes_bloc.dart';
import '../bloc/planner_notes_event.dart';
import '../bloc/planner_notes_state.dart';
import 'planner_note_list.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

class PlannerNotesView extends StatelessWidget {
  final ValueChanged<PlannerNoteEntity> onEdit;
  final VoidCallback onCreate;

  const PlannerNotesView({
    super.key,
    required this.onEdit,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerNotesBloc, PlannerNotesState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, state) =>
          AppSnackBar.showError(context, state.actionError!),
      builder: (context, state) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: PlannerCompactChips<PlannerNoteFilter>(
                  options: PlannerNoteFilter.values,
                  isSelected: (f) => f == state.filter,
                  label: (f) => f == PlannerNoteFilter.all ? 'All' : 'Pinned',
                  onTap: (f) => context.read<PlannerNotesBloc>().add(
                    PlannerNotesRequested(filter: f),
                  ),
                ),
              ),
            ),
            Expanded(child: _body(context, state)),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, PlannerNotesState state) {
    switch (state.status) {
      case PlannerNotesStatus.initial:
      case PlannerNotesStatus.loading:
        return const PlannerSkeletonList();
      case PlannerNotesStatus.failure:
        return AppErrorView(
          message: state.errorMessage,
          screenName: 'Peers Activity Notes',
          onRetry: () => context.read<PlannerNotesBloc>().add(
            const PlannerNotesRequested(),
          ),
        );
      case PlannerNotesStatus.success:
        if (state.notes.isEmpty) {
          return PlannerEmptyState(
            icon: Icons.sticky_note_2_outlined,
            message: state.query.isEmpty
                ? 'No notes yet. Notes stay private to you.'
                : 'No notes match your search.',
            actionLabel: 'Add a note',
            onAction: onCreate,
            footer: const PlannerTemplateSuggestions(
              kind: PlannerTemplateKind.note,
            ),
          );
        }
        return PlannerNoteList(state: state, onEdit: onEdit);
    }
  }
}
