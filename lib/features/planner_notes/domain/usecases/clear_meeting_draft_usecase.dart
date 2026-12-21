import '../repositories/meeting_draft_repository.dart';

class ClearMeetingDraftUseCase {
  final MeetingDraftRepository repository;

  const ClearMeetingDraftUseCase(this.repository);

  Future<void> call() => repository.clear();
}
