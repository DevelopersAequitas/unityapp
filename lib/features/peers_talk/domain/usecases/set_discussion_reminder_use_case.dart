import '../repositories/discussion_rooms_repository.dart';

class SetDiscussionReminderUseCase {
  const SetDiscussionReminderUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<void> call(String id, {required bool enabled}) =>
      _repository.setReminder(id, enabled: enabled);
}
