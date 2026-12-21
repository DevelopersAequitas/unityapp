import '../repositories/planner_calendar_repository.dart';

class OpenCalendarSettingsUseCase {
  final PlannerCalendarRepository repository;

  const OpenCalendarSettingsUseCase(this.repository);

  Future<void> call() => repository.openSystemSettings();
}
