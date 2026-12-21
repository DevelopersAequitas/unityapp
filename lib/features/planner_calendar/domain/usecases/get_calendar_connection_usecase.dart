import '../entities/planner_calendar_connection_entity.dart';
import '../repositories/planner_calendar_repository.dart';

class GetCalendarConnectionUseCase {
  final PlannerCalendarRepository repository;

  const GetCalendarConnectionUseCase(this.repository);

  Future<PlannerCalendarConnectionEntity> call() => repository.getConnection();
}
