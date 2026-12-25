import 'package:equatable/equatable.dart';

/// Free-text records of the guided plan. Each has a few named answers, so one
/// shape serves the member's profile, timeline, lessons and board ideas.
enum VisionEntryKind { profile, timeline, lesson, regret, idea }

class VisionEntryEntity extends Equatable {
  final String id;
  final VisionEntryKind kind;
  final Map<String, String> fields;

  const VisionEntryEntity({
    required this.id,
    required this.kind,
    this.fields = const {},
  });

  String field(String key) => fields[key] ?? '';

  @override
  List<Object?> get props => [id, kind, fields];
}

/// How far the member has got, so the plan can be resumed at any step.
class VisionOverviewEntity extends Equatable {
  final bool hasProfile;
  final int timelineCount;
  final int lessonCount;
  final int ideaCount;
  final int priorityCount;

  const VisionOverviewEntity({
    this.hasProfile = false,
    this.timelineCount = 0,
    this.lessonCount = 0,
    this.ideaCount = 0,
    this.priorityCount = 0,
  });

  @override
  List<Object?> get props => [
    hasProfile,
    timelineCount,
    lessonCount,
    ideaCount,
    priorityCount,
  ];
}

/// One of the four annual priorities, with its planning answers grouped by
/// step: smart, purpose, obstacles and next_action.
class VisionPriorityEntity extends Equatable {
  final String id;
  final int slot;
  final String ideaId;
  final String ideaTitle;
  final String firstStep;
  final Map<String, Map<String, String>> sections;
  final String? goalId;
  final String? taskId;

  const VisionPriorityEntity({
    required this.id,
    required this.slot,
    required this.ideaId,
    required this.ideaTitle,
    this.firstStep = '',
    this.sections = const {},
    this.goalId,
    this.taskId,
  });

  Map<String, String> section(String key) => sections[key] ?? const {};

  bool hasSection(String key) =>
      section(key).values.any((v) => v.trim().isNotEmpty);

  @override
  List<Object?> get props => [
    id,
    slot,
    ideaId,
    ideaTitle,
    firstStep,
    sections,
    goalId,
    taskId,
  ];
}

class VisionBoardEntity extends Equatable {
  final List<VisionEntryEntity> ideas;
  final List<VisionPriorityEntity> priorities;

  const VisionBoardEntity({this.ideas = const [], this.priorities = const []});

  VisionPriorityEntity? inSlot(int slot) {
    for (final p in priorities) {
      if (p.slot == slot) return p;
    }
    return null;
  }

  @override
  List<Object?> get props => [ideas, priorities];
}
