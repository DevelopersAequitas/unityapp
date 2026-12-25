import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../activity_planner/presentation/widgets/planner_sheet_frame.dart';
import '../../../activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../bloc/roadmap_flow_cubit.dart';
import '../bloc/roadmap_flow_state.dart';
import '../widgets/roadmap/roadmap_end.dart';
import '../widgets/roadmap/roadmap_question_view.dart';
import '../widgets/roadmap/roadmap_steps.dart';

/// The roadmap, one question on each screen. Answers are saved on the way, so
/// it can be closed at any time.
class RoadmapScreen extends StatelessWidget {
  const RoadmapScreen({super.key, this.start});

  /// The step to open. Without one it goes on where the member stopped.
  final RoadmapStep? start;

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner;
    return BlocProvider(
      create: (_) => RoadmapFlowCubit(
        vision: deps.vision,
        createGoal: deps.goals.createGoal,
        start: start,
      )..load(),
      child: const _RoadmapView(),
    );
  }
}

class _RoadmapView extends StatelessWidget {
  const _RoadmapView();

  Future<void> _close(BuildContext context) async {
    final navigator = Navigator.of(context);
    if (await context.read<RoadmapFlowCubit>().saveDraft()) navigator.pop();
  }

  Future<void> _showSteps(BuildContext context, RoadmapEntity roadmap) async {
    final cubit = context.read<RoadmapFlowCubit>();
    final step = await showModalBottomSheet<RoadmapStep>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      shape: PlannerSheetFrame.shape,
      builder: (sheet) => PlannerSheetFrame(
        title: 'All steps',
        icon: Icons.format_list_numbered_rounded,
        children: [
          RoadmapSteps(roadmap, onOpen: (step) => Navigator.pop(sheet, step)),
        ],
      ),
    );
    if (step != null) await cubit.jumpTo(step);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<RoadmapFlowCubit, RoadmapFlowState>(
        listenWhen: (a, b) => b.actionError != null || b.isClosing,
        listener: (context, state) {
          if (state.isClosing) Navigator.of(context).pop();
          if (state.actionError case final error?) {
            AppSnackBar.showError(context, error);
          }
        },
        builder: (context, state) {
          final roadmap = state.roadmap;
          return PopScope(
            canPop: state.isClosing || roadmap == null,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _close(context);
            },
            child: PlannerBackdrop(
              child: Scaffold(
                backgroundColor: AppColor.transparent,
                appBar: AppCommonBar(
                  title: 'My roadmap',
                  showBack: true,
                  actions: [
                    if (roadmap != null)
                      IconButton(
                        tooltip: 'All steps',
                        onPressed: () => _showSteps(context, roadmap),
                        icon: const Icon(Icons.format_list_numbered_rounded),
                      ),
                  ],
                ),
                body: SafeArea(
                  child: ResponsiveContainer(
                    maxWidth: 640,
                    child: _body(context, state),
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _body(BuildContext context, RoadmapFlowState state) {
    final cubit = context.read<RoadmapFlowCubit>();
    if (state.loadError case final error?) {
      return AppErrorView(
        message: error,
        screenName: 'Roadmap',
        onRetry: cubit.load,
      );
    }
    final roadmap = state.roadmap;
    if (roadmap == null) return const PlannerSkeletonList();
    if (state.isAtEnd) {
      return RoadmapEnd(
        roadmap: roadmap,
        isBusy: state.isBusy,
        onFinish: (review, addGoals) =>
            cubit.finish(review, addGoals: addGoals),
      );
    }
    return RoadmapQuestionView(state);
  }
}
