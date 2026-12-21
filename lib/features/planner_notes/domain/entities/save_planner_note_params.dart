import 'package:equatable/equatable.dart';
import 'planner_action_item_entity.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import 'planner_note_entity.dart';
import 'planner_note_extras.dart';

/// Input for creating or editing a note. Only [title] is required.
class SavePlannerNoteParams extends Equatable {
  final String title;
  final PlannerNoteTemplate template;
  final String body;
  final bool isPinned;
  final List<String> personIds;
  final List<PlannerActionItemEntity> actionItems;
  final PlannerNoteExtras extras;

  /// People from the phone or typed by hand. They have no Peers id.
  final List<PlannerPersonEntity> externalPeople;

  const SavePlannerNoteParams({
    required this.title,
    this.template = PlannerNoteTemplate.general,
    this.body = '',
    this.isPinned = false,
    this.personIds = const [],
    this.actionItems = const [],
    this.extras = const PlannerNoteExtras(),
    this.externalPeople = const [],
  });

  @override
  List<Object?> get props => [
    title,
    template,
    body,
    isPinned,
    personIds,
    actionItems,
    extras,
    externalPeople,
  ];
}
