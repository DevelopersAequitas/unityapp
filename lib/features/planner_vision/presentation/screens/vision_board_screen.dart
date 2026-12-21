import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/vision_entities.dart';
import '../bloc/vision_board_bloc.dart';
import '../utils/vision_assign_spec.dart';
import '../utils/vision_form_specs.dart';
import '../widgets/vision_idea_tile.dart';
import '../widgets/vision_priority_slots.dart';
import 'vision_form_screen.dart';

/// Ideas arranged by year, with four slots for this year's priorities.
class VisionBoardScreen extends StatelessWidget {
  const VisionBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vision = context.read<AppDependencies>().planner.vision;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => VisionBoardBloc(
        getBoard: vision.getBoard,
        deleteEntry: vision.deleteEntry,
        removePriority: vision.removePriority,
      )..add(const VisionBoardRequested()),
      child: BlocConsumer<VisionBoardBloc, VisionBoardState>(
        listenWhen: (a, b) => b.actionError != null,
        listener: (context, s) =>
            AppSnackBar.showError(context, s.actionError!),
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: 'Vision board', showBack: true),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: _body(context, s, p),
            ),
            floatingActionButton: PlannerFloatingSave(
              isLoading: false,
              label: 'Add an idea',
              onPressed: () => _editIdea(context, null),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, VisionBoardState s, PlannerPalette p) {
    final bloc = context.read<VisionBoardBloc>();
    switch (s.status) {
      case VisionBoardStatus.loading:
        return const PlannerSkeletonList();
      case VisionBoardStatus.failure:
        return AppErrorView(
          message: s.errorMessage,
          screenName: 'Vision board',
          onRetry: () => bloc.add(const VisionBoardRequested()),
        );
      case VisionBoardStatus.success:
        final ideas = [...s.board.ideas]
          ..sort(
            (a, b) => (int.tryParse(a.field('year')) ?? 0).compareTo(
              int.tryParse(b.field('year')) ?? 0,
            ),
          );
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          children: [
            PlannerSectionCard(
              title: 'Choose four priorities for the next 12 months',
              icon: Icons.flag_outlined,
              child: VisionPrioritySlots(
                board: s.board,
                onOpen: (pr) => _openPlan(context, pr),
              ),
            ),
            if (ideas.isEmpty)
              PlannerEmptyState(
                icon: Icons.lightbulb_outline,
                message: 'Add the ideas you want to grow into over ten years.',
                actionLabel: 'Add an idea',
                onAction: () => _editIdea(context, null),
              ),
            for (final idea in ideas) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Year ${idea.field('year')}',
                  style: AppTypography.labelSmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: VisionIdeaTile(
                  idea: idea,
                  priority: _priorityFor(s.board, idea),
                  onEdit: () => _editIdea(context, idea),
                  onMakePriority: () => _assign(context, idea, s.board),
                  onDelete: () => bloc.add(VisionIdeaDeleted(idea.id)),
                ),
              ),
            ],
          ],
        );
    }
  }

  VisionPriorityEntity? _priorityFor(
    VisionBoardEntity b,
    VisionEntryEntity idea,
  ) {
    for (final pr in b.priorities) {
      if (pr.ideaId == idea.id) return pr;
    }
    return null;
  }

  Future<void> _editIdea(BuildContext context, VisionEntryEntity? idea) async {
    final vision = context.read<AppDependencies>().planner.vision;
    final bloc = context.read<VisionBoardBloc>();
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerVisionForm,
      arguments: VisionFormArgs(
        spec: VisionFormSpecs.idea,
        initial: idea?.fields ?? const {},
        save: (v) async {
          await vision.saveEntry(VisionEntryKind.idea, idea?.id, v);
        },
      ),
    );
    if (saved == true) bloc.add(const VisionBoardRequested());
  }

  /// Slot and first step. A later ambition needs a smaller first step.
  Future<void> _assign(
    BuildContext context,
    VisionEntryEntity idea,
    VisionBoardEntity board,
  ) async {
    final vision = context.read<AppDependencies>().planner.vision;
    final bloc = context.read<VisionBoardBloc>();
    final later = (int.tryParse(idea.field('year')) ?? 1) > 1;
    final freeSlot = [
      1,
      2,
      3,
      4,
    ].firstWhere((s) => board.inSlot(s) == null, orElse: () => 1);
    final saved = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerVisionForm,
      arguments: VisionFormArgs(
        spec: VisionAssignSpec.build(later: later),
        initial: {'slot': '$freeSlot'},
        save: (v) async {
          await vision.assignPriority(
            idea.id,
            int.parse(v['slot']!),
            v['first_step'] ?? '',
          );
        },
      ),
    );
    if (saved == true) bloc.add(const VisionBoardRequested());
  }

  Future<void> _openPlan(BuildContext context, VisionPriorityEntity pr) async {
    final bloc = context.read<VisionBoardBloc>();
    await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerVisionPriority,
      arguments: pr,
    );
    bloc.add(const VisionBoardRequested());
  }
}
