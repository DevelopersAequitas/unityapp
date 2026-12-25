import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/router/app_router.dart';
import '../../../domain/entities/roadmap_entities.dart';
import '../../../domain/entities/vision_entities.dart';
import '../../bloc/roadmap_flow_cubit.dart';
import '../../bloc/roadmap_flow_state.dart';
import '../../screens/vision_form_screen.dart';
import '../../utils/roadmap_question.dart';
import '../../utils/vision_form_spec.dart';
import '../../utils/vision_form_specs.dart';
import 'roadmap_entry_tile.dart';
import 'roadmap_goals_answer.dart';
import 'roadmap_list_answer.dart';
import 'roadmap_text_answer.dart';
import 'roadmap_wishes_answer.dart';

/// The right input for the question on screen.
class RoadmapAnswer extends StatelessWidget {
  const RoadmapAnswer(this.state, {super.key});
  final RoadmapFlowState state;

  /// The longer form, for everything there is to say about one entry.
  Future<void> _openForm(
    BuildContext context,
    VisionFormSpec spec,
    VisionEntryKind kind,
    VisionEntryEntity? entry,
  ) async {
    final cubit = context.read<RoadmapFlowCubit>();
    final isSaved = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerVisionForm,
      arguments: VisionFormArgs(
        spec: spec,
        initial: entry?.fields ?? const {},
        save: (values) async {
          await cubit.vision.saveEntry(kind, entry?.id, values);
        },
      ),
    );
    if (isSaved == true) await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoadmapFlowCubit>();
    final question = state.question!;
    final roadmap = state.roadmap!;
    final ideas = roadmap.pages[question.page]?.ideas ?? const <String>[];
    return switch (question.input) {
      RoadmapInput.text => RoadmapTextAnswer(
        key: ValueKey('${question.page}-${question.goal?.id}'),
        text: state.draft,
        ideas: ideas,
        isMultiple: question.isMultiple,
        onChanged: cubit.typed,
      ),
      RoadmapInput.list => RoadmapListAnswer(
        key: ValueKey(question.page),
        entries: roadmap.of(question.kind!),
        field: question.field,
        ideas: ideas,
        isBusy: state.isBusy,
        onAdd: (text) => cubit.addEntry(question.kind!, {question.field: text}),
        onDelete: cubit.deleteEntry,
        onOpen: question.kind == VisionEntryKind.lesson
            ? (entry) => _openForm(
                context,
                VisionFormSpecs.lesson,
                VisionEntryKind.lesson,
                entry,
              )
            : null,
      ),
      RoadmapInput.timeline => _timeline(context, roadmap),
      RoadmapInput.wishes => RoadmapWishesAnswer(
        wishes: roadmap.wishes,
        ideas: ideas,
        isBusy: state.isBusy,
        onAdd: (title, year) => cubit.addEntry(VisionEntryKind.idea, {
          'title': title,
          'year': year,
        }),
        onYear: (wish, year) => cubit.updateEntry(wish, {'year': year}),
        onDelete: cubit.deleteEntry,
      ),
      RoadmapInput.topGoals => RoadmapGoalsAnswer(
        roadmap: roadmap,
        isBusy: state.isBusy,
        onPick: cubit.pickGoal,
        onDrop: cubit.dropGoal,
        onAddWishes: () => cubit.jumpTo(RoadmapStep.wishes),
      ),
    };
  }

  Widget _timeline(BuildContext context, RoadmapEntity roadmap) {
    void open([VisionEntryEntity? entry]) => _openForm(
      context,
      VisionFormSpecs.timeline,
      VisionEntryKind.timeline,
      entry,
    );
    return Column(
      children: [
        for (final entry in roadmap.of(VisionEntryKind.timeline))
          RoadmapEntryTile(
            text: entry.field('period'),
            detail: [
              entry.field('milestone'),
              entry.field('achievement'),
            ].where((text) => text.isNotEmpty).join(' · '),
            onTap: state.isBusy ? null : () => open(entry),
            onDelete: state.isBusy
                ? null
                : () => context.read<RoadmapFlowCubit>().deleteEntry(entry),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: state.isBusy ? null : open,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a period'),
          ),
        ),
      ],
    );
  }
}
