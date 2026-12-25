import 'package:equatable/equatable.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../../domain/entities/vision_entities.dart';

enum RoadmapInput { text, list, timeline, wishes, topGoals }

/// One screen of the roadmap: one question and where its answer is kept.
class RoadmapQuestion extends Equatable {
  const RoadmapQuestion(
    this.step,
    this.page,
    this.input, {
    this.field = '',
    this.section,
    this.kind,
    this.goal,
  });

  final RoadmapStep step;

  /// The key of its words in [RoadmapEntity.pages].
  final String page;
  final RoadmapInput input;
  final String field;

  /// Set when the answer belongs to [goal], otherwise it is about the member.
  final String? section;
  final VisionEntryKind? kind;
  final VisionPriorityEntity? goal;

  /// Several ideas can be picked, not one instead of the other.
  bool get isMultiple => page != 'one_word';

  String saved(RoadmapEntity roadmap) => section == null
      ? roadmap.profile[field] ?? ''
      : goal?.section(section!)[field] ?? '';

  static List<RoadmapQuestion> all(RoadmapEntity roadmap) {
    List<RoadmapQuestion> eachGoal(
      RoadmapStep step,
      String page,
      String section,
      String field,
    ) => [
      for (final goal in roadmap.priorities)
        RoadmapQuestion(
          step,
          page,
          RoadmapInput.text,
          field: field,
          section: section,
          goal: goal,
        ),
    ];
    const text = RoadmapInput.text, list = RoadmapInput.list;
    return [
      const RoadmapQuestion(
        RoadmapStep.aboutMe,
        'one_word',
        text,
        field: 'one_word',
      ),
      const RoadmapQuestion(
        RoadmapStep.aboutMe,
        'mission',
        text,
        field: 'mission',
      ),
      const RoadmapQuestion(
        RoadmapStep.aboutMe,
        'next_chapter',
        text,
        field: 'next_chapter',
      ),
      const RoadmapQuestion(
        RoadmapStep.timeline,
        'timeline',
        RoadmapInput.timeline,
        kind: VisionEntryKind.timeline,
      ),
      const RoadmapQuestion(
        RoadmapStep.proud,
        'proud',
        list,
        field: 'proud_moment',
        kind: VisionEntryKind.lesson,
      ),
      const RoadmapQuestion(
        RoadmapStep.regrets,
        'regrets',
        list,
        field: 'regret',
        kind: VisionEntryKind.regret,
      ),
      const RoadmapQuestion(
        RoadmapStep.wishes,
        'wishes',
        RoadmapInput.wishes,
        field: 'title',
        kind: VisionEntryKind.idea,
      ),
      const RoadmapQuestion(
        RoadmapStep.topGoals,
        'top4',
        RoadmapInput.topGoals,
      ),
      ...eachGoal(RoadmapStep.why, 'why', 'purpose', 'why_now'),
      ...eachGoal(RoadmapStep.skills, 'skills', 'purpose', 'skill'),
      ...eachGoal(
        RoadmapStep.obstacles,
        'obstacles',
        'obstacles',
        'main_constraint',
      ),
      const RoadmapQuestion(
        RoadmapStep.become,
        'become',
        text,
        field: 'person_to_be',
      ),
    ];
  }

  /// Where [step] starts. Steps about goals wait until goals are picked.
  static int indexOf(List<RoadmapQuestion> questions, RoadmapStep step) {
    final index = questions.indexWhere((q) => q.step == step);
    return index >= 0
        ? index
        : questions.indexWhere((q) => q.step == RoadmapStep.topGoals);
  }

  @override
  List<Object?> get props => [step, page, input, field, section, kind, goal];
}
