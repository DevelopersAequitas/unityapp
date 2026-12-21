import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_person_entity.dart';
import 'package:unity_app/features/planner_milestones/data/models/planner_milestone_request_model.dart';
import 'package:unity_app/features/planner_milestones/domain/entities/milestone_params.dart';

void main() {
  test('a contact typed by hand goes as external_person, not person_id', () {
    final body = PlannerMilestoneRequestModel.save(
      SavePlannerMilestoneParams(
        title: 'Contract signed',
        targetDate: DateTime(2027, 3, 1),
        externalPerson: const PlannerPersonEntity(
          id: '',
          name: 'Rajesh',
          phone: '99',
        ),
      ),
    );
    expect(body['person_id'], isNull);
    expect((body['external_person'] as Map)['name'], 'Rajesh');
  });

  test('no contact sends neither', () {
    final body = PlannerMilestoneRequestModel.save(
      SavePlannerMilestoneParams(title: 'T', targetDate: DateTime(2027, 3, 1)),
    );
    expect(body['external_person'], isNull);
  });
}
