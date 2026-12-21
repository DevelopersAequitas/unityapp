import '../entities/planner_calendar_connection_entity.dart';
import '../repositories/planner_calendar_repository.dart';

class DisconnectDeviceCalendarUseCase {
  final PlannerCalendarRepository repository;

  const DisconnectDeviceCalendarUseCase(this.repository);

  Future<PlannerCalendarConnectionEntity> call() => repository.disconnect();
}
