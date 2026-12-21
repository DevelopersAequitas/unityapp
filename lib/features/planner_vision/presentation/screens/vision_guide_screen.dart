import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/vision_entities.dart';
import '../bloc/vision_overview_cubit.dart';
import '../utils/vision_form_specs.dart';
import '../widgets/vision_step_tile.dart';
import 'vision_form_screen.dart';

/// The optional guided plan. Every step is private and can be skipped.
class VisionGuideScreen extends StatelessWidget {
  const VisionGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vision = context.read<AppDependencies>().planner.vision;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => VisionOverviewCubit(vision.getOverview)..load(),
      child: BlocBuilder<VisionOverviewCubit, VisionOverviewState>(
        builder: (context, s) {
          final cubit = context.read<VisionOverviewCubit>();
          final o = s.overview;
          Future<void> go(String route, [Object? args]) async {
            await Navigator.pushNamed(context, route, arguments: args);
            cubit.load();
          }

          return PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(title: 'Guided plan', showBack: true),
              body: ResponsiveContainer(
                maxWidth: 640,
                child: s.status == VisionOverviewStatus.failure
                    ? AppErrorView(
                        message: s.errorMessage,
                        screenName: 'Guided plan',
                        onRetry: cubit.load,
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          PlannerSectionCard(
                            title: 'Private by design',
                            icon: Icons.lock_outline,
                            child: Text(
                              'Save privately and resume at any step. Nothing here is shared.',
                              style: AppTypography.bodySmall.copyWith(
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                          VisionStepTile(
                            number: 1,
                            title: 'About me',
                            subtitle: 'One word, mission and next chapter',
                            done: o.hasProfile,
                            onTap: () => go(
                              AppRoutes.activityPlannerVisionForm,
                              VisionFormArgs(
                                spec: VisionFormSpecs.profile,
                                initial: const {},
                                save: (v) async {
                                  await vision.saveEntry(
                                    VisionEntryKind.profile,
                                    null,
                                    v,
                                  );
                                },
                              ),
                            ),
                          ),
                          VisionStepTile(
                            number: 2,
                            title: 'Timeline',
                            subtitle: '${o.timelineCount} turning points',
                            done: o.timelineCount > 0,
                            onTap: () =>
                                go(AppRoutes.activityPlannerVisionTimeline),
                          ),
                          VisionStepTile(
                            number: 3,
                            title: 'Lessons',
                            subtitle: '${o.lessonCount} lessons',
                            done: o.lessonCount > 0,
                            onTap: () =>
                                go(AppRoutes.activityPlannerVisionLessons),
                          ),
                          VisionStepTile(
                            number: 4,
                            title: 'Vision board',
                            subtitle:
                                '${o.ideaCount} ideas · ${o.priorityCount} of 4 priorities',
                            done: o.priorityCount > 0,
                            onTap: () =>
                                go(AppRoutes.activityPlannerVisionBoard),
                          ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
