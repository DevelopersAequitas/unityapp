import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_editor_state.dart';
import 'package:unity_app/features/planner_goals/presentation/screens/planner_goal_editor_screen.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/vision_entities.dart';
import '../bloc/vision_priority_cubit.dart';
import '../utils/vision_form_spec.dart';
import '../utils/vision_form_specs.dart';
import '../widgets/vision_step_tile.dart';
import 'vision_form_screen.dart';

/// SMART review, purpose, obstacles and next action for one priority.
class VisionPriorityScreen extends StatelessWidget {
  final VisionPriorityEntity priority;

  const VisionPriorityScreen({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final vision = context.read<AppDependencies>().planner.vision;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => VisionPriorityCubit(
        priority: priority,
        saveSection: vision.savePrioritySection,
        createTask: vision.createNextActionTask,
      ),
      child: BlocConsumer<VisionPriorityCubit, VisionPriorityState>(
        listenWhen: (a, b) => b.actionError != null || b.infoMessage != null,
        listener: (context, s) {
          if (s.actionError != null)
            AppSnackBar.showError(context, s.actionError!);
          if (s.infoMessage != null)
            AppSnackBar.showSuccess(context, s.infoMessage!);
        },
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(
              title: 'Priority ${s.priority.slot}',
              showBack: true,
            ),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                children: [
                  PlannerSectionCard(
                    title: 'Your priority',
                    icon: Icons.flag_outlined,
                    child: Text(
                      s.priority.ideaTitle,
                      style: AppTypography.titleMedium.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  _step(
                    context,
                    s,
                    1,
                    'SMART review',
                    'Specific, measurable, achievable, relevant, time-bound',
                    'smart',
                    VisionFormSpecs.smart,
                  ),
                  _step(
                    context,
                    s,
                    2,
                    'Purpose',
                    'Why now, and who you want to be',
                    'purpose',
                    VisionFormSpecs.purpose,
                  ),
                  _step(
                    context,
                    s,
                    3,
                    'Identify obstacles',
                    'Constraints and countermeasures',
                    'obstacles',
                    VisionFormSpecs.obstacles,
                  ),
                  _step(
                    context,
                    s,
                    4,
                    'Next action',
                    'A step you can schedule',
                    'next_action',
                    VisionFormSpecs.nextAction,
                  ),
                  if (s.priority.hasSection('next_action'))
                    TextButton(
                      onPressed: s.isBusy
                          ? null
                          : () => context.read<VisionPriorityCubit>().linkTask(
                              addToToday: true,
                            ),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        'Add to Today',
                        style: TextStyle(color: p.accent),
                      ),
                    ),
                ],
              ),
            ),
            floatingActionButton: PlannerFloatingSave(
              label:
                  s.priority.taskId == null &&
                      s.priority.hasSection('next_action')
                  ? 'Create linked task'
                  : 'Create goal from priority',
              isLoading: s.isBusy,
              onPressed: () =>
                  s.priority.taskId == null &&
                      s.priority.hasSection('next_action')
                  ? context.read<VisionPriorityCubit>().linkTask(
                      addToToday: false,
                    )
                  : _createGoal(context, s.priority),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }

  Widget _step(
    BuildContext context,
    VisionPriorityState s,
    int n,
    String title,
    String subtitle,
    String section,
    VisionFormSpec spec,
  ) {
    final cubit = context.read<VisionPriorityCubit>();
    return VisionStepTile(
      number: n,
      title: title,
      subtitle: subtitle,
      done: s.priority.hasSection(section),
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.activityPlannerVisionForm,
        arguments: VisionFormArgs(
          spec: spec,
          initial: s.priority.section(section),
          save: (values) => cubit.save(section, values),
        ),
      ),
    );
  }

  Future<void> _createGoal(
    BuildContext context,
    VisionPriorityEntity pr,
  ) async {
    final cubit = context.read<VisionPriorityCubit>();
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerGoalEditor,
      arguments: PlannerGoalEditorArgs(
        seed: PlannerGoalSeed(name: pr.ideaTitle, priorityId: pr.id),
      ),
    );
    if (changed == true) cubit.goalCreated();
  }
}
