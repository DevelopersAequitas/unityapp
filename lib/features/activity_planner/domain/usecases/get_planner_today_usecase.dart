import '../entities/planner_today_entity.dart';
import '../repositories/planner_repository.dart';

class GetPlannerTodayUseCase {
  final PlannerRepository repository;

  const GetPlannerTodayUseCase(this.repository);

  Future<PlannerTodayEntity> call(DateTime date) => repository.getToday(date);
}
