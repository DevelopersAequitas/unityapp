import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../../../core/theme/app_color.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_editor_state.dart';
import 'package:unity_app/features/planner_goals/presentation/screens/planner_goal_editor_screen.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/vision_entities.dart';
import '../bloc/vision_entries_bloc.dart';
import '../utils/vision_form_specs.dart';
import '../widgets/vision_entry_tile.dart';
import 'vision_form_screen.dart';

/// Timeline entries or lessons. Both are private reflections.
class VisionEntriesScreen extends StatelessWidget {
  final VisionEntryKind kind;

  const VisionEntriesScreen({super.key, required this.kind});

  bool get _timeline => kind == VisionEntryKind.timeline;

  @override
  Widget build(BuildContext context) {
    final vision = context.read<AppDependencies>().planner.vision;
    return BlocProvider(
      create: (_) => VisionEntriesBloc(
        kind: kind,
        getEntries: vision.getEntries,
        deleteEntry: vision.deleteEntry,
      )..add(const VisionEntriesRequested()),
      child: BlocConsumer<VisionEntriesBloc, VisionEntriesState>(
        listenWhen: (a, b) => b.actionError != null || b.errorMessage != null,
        listener: (context, s) =>
            AppSnackBar.showError(context, s.actionError ?? s.errorMessage!),
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(
              title: _timeline ? 'My timeline' : 'Lessons',
              showBack: true,
            ),
            body: ResponsiveContainer(maxWidth: 640, child: _body(context, s)),
            floatingActionButton: PlannerFloatingSave(
              isLoading: false,
              label: _timeline ? 'Add a turning point' : 'Add a lesson',
              onPressed: () => _open(context, null),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, VisionEntriesState s) {
    final bloc = context.read<VisionEntriesBloc>();
    switch (s.status) {
      case VisionEntriesStatus.loading:
        return const PlannerSkeletonList();
      case VisionEntriesStatus.failure:
        return AppErrorView(
          message: s.errorMessage,
          screenName: 'Vision entries',
          onRetry: () => bloc.add(const VisionEntriesRequested()),
        );
      case VisionEntriesStatus.success:
        if (s.entries.isEmpty) {
          return PlannerEmptyState(
            icon: _timeline ? Icons.timeline_outlined : Icons.lightbulb_outline,
            message: _timeline
                ? 'Add the moments that shaped your journey. They stay private.'
                : 'Note what you learned from the things you are proud of.',
            actionLabel: _timeline ? 'Add a turning point' : 'Add a lesson',
            onAction: () => _open(context, null),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          itemCount: s.entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final e = s.entries[i];
            return VisionEntryTile(
              entry: e,
              onTap: () => _open(context, e),
              onDelete: () => bloc.add(VisionEntryDeleted(e.id)),
              onDraftGoal: !_timeline && e.field('next_step').isNotEmpty
                  ? () => Navigator.pushNamed(
                      context,
                      AppRoutes.activityPlannerGoalEditor,
                      arguments: PlannerGoalEditorArgs(
                        seed: PlannerGoalSeed(name: e.field('next_step')),
                      ),
                    )
                  : null,
            );
          },
        );
    }
  }

  Future<void> _open(BuildContext context, VisionEntryEntity? entry) async {
    final vision = context.read<AppDependencies>().planner.vision;
    final bloc = context.read<VisionEntriesBloc>();
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerVisionForm,
      arguments: VisionFormArgs(
        spec: _timeline ? VisionFormSpecs.timeline : VisionFormSpecs.lesson,
        initial: entry?.fields ?? const {},
        save: (values) async {
          await vision.saveEntry(kind, entry?.id, values);
        },
      ),
    );
    if (saved == true) bloc.add(const VisionEntriesRequested());
  }
}
