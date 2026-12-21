import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import 'planner_action_item_entity.dart';
import 'planner_note_extras.dart';

enum PlannerNoteTemplate { general, meeting }

/// A private note. Notes are never shared; sharing a linked task leaves the
/// original note untouched.
class PlannerNoteEntity extends Equatable {
  final String id;
  final String title;
  final PlannerNoteTemplate template;
  final String body;
  final bool isPinned;
  final List<PlannerPersonEntity> people;
  final List<PlannerActionItemEntity> actionItems;
  final DateTime? updatedAt;
  final PlannerNoteExtras extras;

  const PlannerNoteEntity({
    required this.id,
    required this.title,
    this.template = PlannerNoteTemplate.general,
    this.body = '',
    this.isPinned = false,
    this.people = const [],
    this.actionItems = const [],
    this.updatedAt,
    this.extras = const PlannerNoteExtras(),
  });

  int get openActionItems => actionItems.where((i) => !i.isDone).length;

  @override
  List<Object?> get props => [
    id,
    title,
    template,
    body,
    isPinned,
    people,
    actionItems,
    updatedAt,
    extras,
  ];
}
