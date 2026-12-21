import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/widgets/planner_empty_state.dart';
import '../../../activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../bloc/planner_notes_bloc.dart';
import '../bloc/planner_notes_event.dart';
import '../bloc/planner_notes_state.dart';
import 'planner_note_tile.dart';

/// The Recorded tab: meetings that were recorded and saved before, newest
/// first. Tapping one opens it. It loads each time the tab is opened.
class RecordMeetingRecorded extends StatelessWidget {
  const RecordMeetingRecorded({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner.notes;
    return BlocProvider(
      create: (_) =>
          PlannerNotesBloc(getNotes: deps.getNotes)
            ..add(const PlannerNotesRequested()),
      child: BlocBuilder<PlannerNotesBloc, PlannerNotesState>(
        builder: (context, s) {
          final bloc = context.read<PlannerNotesBloc>();
          if (s.status == PlannerNotesStatus.failure) {
            return AppErrorView(
              message: s.errorMessage,
              screenName: 'Recorded meetings',
              onRetry: () => bloc.add(const PlannerNotesRequested()),
            );
          }
          if (s.status != PlannerNotesStatus.success) {
            return const PlannerSkeletonList();
          }
          final meetings = [
            for (final n in s.notes)
              if (n.template == PlannerNoteTemplate.meeting) n,
          ];
          if (meetings.isEmpty) {
            // More pages may hold meetings: keep looking before saying none.
            if (s.hasMore) {
              bloc.add(const PlannerNotesLoadMoreRequested());
              return const PlannerSkeletonList();
            }
            return PlannerEmptyState(
              icon: Icons.mic_none_outlined,
              message:
                  'No recorded meetings yet. Record one and it appears here.',
              actionLabel: 'Record a meeting',
              onAction: () => DefaultTabController.of(context).animateTo(0),
            );
          }
          return ResponsiveContainer(
            maxWidth: 640,
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.metrics.extentAfter < 200) {
                  bloc.add(const PlannerNotesLoadMoreRequested());
                }
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                itemCount: meetings.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => PlannerNoteTile(
                  note: meetings[i],
                  onTap: () => Navigator.of(context).pushNamed(
                    AppRoutes.activityPlannerNoteEditor,
                    arguments: meetings[i],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
