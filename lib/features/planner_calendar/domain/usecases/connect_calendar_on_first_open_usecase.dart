import '../repositories/planner_calendar_repository.dart';

/// The first time the member opens the Calendar, offer their phone calendar:
/// the system asks for access once, and on yes the events appear. Never asks
/// twice. Returns true when it asked.
class ConnectCalendarOnFirstOpenUseCase {
  final PlannerCalendarRepository repository;

  const ConnectCalendarOnFirstOpenUseCase(this.repository);

  Future<bool> call() async {
    if (!await repository.claimFirstAsk()) return false;
    await repository.connect();
    return true;
  }
}
