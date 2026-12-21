import '../entities/planner_calendar_connection_entity.dart';
import '../repositories/planner_calendar_repository.dart';

class SetDeviceCalendarSelectedUseCase {
  final PlannerCalendarRepository repository;

  const SetDeviceCalendarSelectedUseCase(this.repository);

  Future<PlannerCalendarConnectionEntity> call(String id, bool selected) {
    return repository.setCalendarSelected(id, selected);
  }
}
