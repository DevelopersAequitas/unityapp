import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/milestone_params.dart';

class PlannerMilestoneRequestModel {
  const PlannerMilestoneRequestModel._();

  static Map<String, dynamic> save(SavePlannerMilestoneParams p) => {
    'title': p.title.trim(),
    'category': 'business',
    'target_date': PlannerJson.formatDate(p.targetDate),
    'goal_id': p.goalId,
    'person_id': p.personId,
    'external_person': p.externalPerson == null
        ? null
        : {
            'name': p.externalPerson!.name,
            'phone': p.externalPerson!.phone,
            'company': p.externalPerson!.company,
          },
    'reminder_days_before': p.reminderDays,
    'has_anniversary': p.hasAnniversary,
  };

  static Map<String, dynamic> achieve(AchieveMilestoneParams p) => {
    'achieved_on': PlannerJson.formatDate(p.actualDate),
    if (p.evidenceUrl != null)
      'evidence': {'url': p.evidenceUrl, 'name': p.evidenceName},
    'has_anniversary': p.hasAnniversary,
  };
}
