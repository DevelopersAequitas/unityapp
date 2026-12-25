import 'package:equatable/equatable.dart';
import 'vision_entities.dart';

/// The ten steps of the 10-year roadmap, in order. [key] is the server's name.
enum RoadmapStep {
  aboutMe('about_me', 'About me', RoadmapGroup.whoIAm),
  timeline('timeline', 'Timeline of my life', RoadmapGroup.whoIAm),
  proud('proud', 'Proud of', RoadmapGroup.whoIAm),
  regrets('regrets', 'Regrets', RoadmapGroup.whoIAm),
  wishes('wishes', '10-year wishes', RoadmapGroup.whatIWant),
  topGoals('top4', 'Top 4 goals', RoadmapGroup.whatIWant),
  why('why', 'Why they matter', RoadmapGroup.whatIWant),
  skills('skills', 'Skills I need', RoadmapGroup.howIGetThere),
  obstacles('obstacles', 'Obstacles', RoadmapGroup.howIGetThere),
  become('become', 'Who I must become', RoadmapGroup.howIGetThere);

  const RoadmapStep(this.key, this.title, this.group);
  final String key, title;
  final RoadmapGroup group;

  static RoadmapStep? byKey(Object? key) {
    for (final step in values) {
      if (step.key == key) return step;
    }
    return null;
  }
}

enum RoadmapGroup {
  whoIAm('Who I am'),
  whatIWant('What I want'),
  howIGetThere('How I get there');

  const RoadmapGroup(this.title);
  final String title;
}

enum RoadmapStepStatus { todo, skipped, done }

enum RoadmapReview {
  monthly('Monthly'),
  quarterly('Every 3 months'),
  yearly('Yearly'),
  off('Off');

  const RoadmapReview(this.label);
  final String label;
}

/// The words of one question. Admins can change them.
class RoadmapPageEntity extends Equatable {
  const RoadmapPageEntity({
    this.question = '',
    this.hint = '',
    this.ideas = const [],
  });
  final String question, hint;
  final List<String> ideas;

  @override
  List<Object?> get props => [question, hint, ideas];
}

class RoadmapEntity extends Equatable {
  const RoadmapEntity({
    this.pages = const {},
    this.rules = const [],
    this.profile = const {},
    this.entries = const {},
    this.priorities = const [],
    this.statuses = const {},
    this.nextStep,
    this.isFinished = false,
    this.review = RoadmapReview.monthly,
    this.isReviewDue = false,
  });

  final Map<String, RoadmapPageEntity> pages;
  final List<String> rules;
  final Map<String, String> profile;
  final Map<VisionEntryKind, List<VisionEntryEntity>> entries;
  final List<VisionPriorityEntity> priorities;
  final Map<RoadmapStep, RoadmapStepStatus> statuses;

  /// Null when every step is done or skipped.
  final RoadmapStep? nextStep;
  final bool isFinished, isReviewDue;
  final RoadmapReview review;

  int get doneCount =>
      statuses.values.where((s) => s == RoadmapStepStatus.done).length;
  bool isDone(RoadmapStep step) => statuses[step] == RoadmapStepStatus.done;
  List<VisionEntryEntity> of(VisionEntryKind kind) => entries[kind] ?? const [];
  List<VisionEntryEntity> get wishes => of(VisionEntryKind.idea);

  VisionPriorityEntity? priorityOf(String ideaId) {
    for (final priority in priorities) {
      if (priority.ideaId == ideaId) return priority;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    pages,
    rules,
    profile,
    entries,
    priorities,
    statuses,
    nextStep,
    isFinished,
    review,
    isReviewDue,
  ];
}

/// Only what is set is sent.
class RoadmapChange extends Equatable {
  const RoadmapChange({
    this.skipStep,
    this.review,
    this.isFinishing = false,
    this.isReviewed = false,
  });
  final RoadmapStep? skipStep;
  final RoadmapReview? review;
  final bool isFinishing, isReviewed;

  @override
  List<Object?> get props => [skipStep, review, isFinishing, isReviewed];
}
