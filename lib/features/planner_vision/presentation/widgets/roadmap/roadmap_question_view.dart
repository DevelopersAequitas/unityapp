import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/roadmap_entities.dart';
import '../../bloc/roadmap_flow_cubit.dart';
import '../../bloc/roadmap_flow_state.dart';
import 'roadmap_answer.dart';
import 'roadmap_card.dart';

/// One question with its answer, and Back, Skip and Next under it.
class RoadmapQuestionView extends StatelessWidget {
  const RoadmapQuestionView(this.state, {super.key});
  final RoadmapFlowState state;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final question = state.question!;
    final page =
        state.roadmap!.pages[question.page] ?? const RoadmapPageEntity();
    final number = question.step.index + 1;
    final total = RoadmapStep.values.length;
    final small = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return Column(
      children: [
        Expanded(
          child: ListView(
            // Each question starts at the top.
            key: PageStorageKey('${question.page}-${question.goal?.id}'),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Step $number of $total · ${question.step.title}',
                style: small,
              ),
              const SizedBox(height: 8),
              RoadmapProgress(number / total),
              const SizedBox(height: 24),
              Semantics(
                header: true,
                child: Text(
                  page.question.replaceAll(
                    '{goal}',
                    question.goal?.ideaTitle ?? '',
                  ),
                  style: AppTypography.titleLarge.copyWith(
                    color: p.textPrimary,
                  ),
                ),
              ),
              if (page.hint.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  page.hint,
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              RoadmapAnswer(state),
            ],
          ),
        ),
        _buttons(context, p),
      ],
    );
  }

  Widget _buttons(BuildContext context, PlannerPalette p) {
    final cubit = context.read<RoadmapFlowCubit>();
    final isBusy = state.isBusy;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          if (state.index > 0)
            TextButton(
              onPressed: isBusy ? null : cubit.back,
              child: const Text('Back'),
            ),
          TextButton(
            onPressed: isBusy ? null : cubit.skip,
            child: Text('Skip', style: TextStyle(color: p.textSecondary)),
          ),
          const Spacer(),
          FilledButton(
            onPressed: isBusy ? null : cubit.next,
            style: FilledButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: AppColor.white,
              minimumSize: const Size(120, 48),
              shape: const StadiumBorder(),
            ),
            child: isBusy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Next'),
          ),
        ],
      ),
    );
  }
}
