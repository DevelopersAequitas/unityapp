import '../entities/planner_calendar_event_entity.dart';
import '../repositories/planner_calendar_repository.dart';

class GetPlannerCalendarEventsUseCase {
  final PlannerCalendarRepository repository;

  const GetPlannerCalendarEventsUseCase(this.repository);

  Future<List<PlannerCalendarEventEntity>> call(DateTime from, DateTime to) {
    return repository.getEvents(from, to);
  }
}
