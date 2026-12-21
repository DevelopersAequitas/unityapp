import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import '../../../activity_planner/domain/entities/save_planner_task_params.dart';
import '../../../activity_planner/domain/usecases/create_planner_task_usecase.dart';
import 'card_after_save.dart';

/// Makes the follow-up reminder a Peers Activity task, using the planner's own
/// task use case. The contact is linked to it as a person.
class CardFollowUpTasks {
  const CardFollowUpTasks._();

  static CardFollowUpTask create(CreatePlannerTaskUseCase createTask) {
    return (card, note, due) async {
      await createTask(
        SavePlannerTaskParams(
          title: 'Follow up with ${card.name}',
          description: [
            card.headline,
            card.phone,
            card.email,
            if (note.trim().isNotEmpty) 'Met: ${note.trim()}',
          ].where((s) => s.trim().isNotEmpty).join('\n'),
          dueAt: due,
          isAllDay: true,
          externalPeople: [
            PlannerPersonEntity(
              id: '',
              name: card.name,
              company: card.company.isEmpty ? null : card.company,
              phone: card.phone.isEmpty ? null : card.phone,
            ),
          ],
        ),
      );
    };
  }
}
