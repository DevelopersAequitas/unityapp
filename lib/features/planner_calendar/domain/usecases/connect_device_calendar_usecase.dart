import '../entities/planner_calendar_connection_entity.dart';
import '../repositories/planner_calendar_repository.dart';

class ConnectDeviceCalendarUseCase {
  final PlannerCalendarRepository repository;

  const ConnectDeviceCalendarUseCase(this.repository);

  Future<PlannerCalendarConnectionEntity> call() => repository.connect();
}
