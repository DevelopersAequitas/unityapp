import '../entities/meeting_draft.dart';
import '../repositories/meeting_draft_repository.dart';

class LoadMeetingDraftUseCase {
  final MeetingDraftRepository repository;

  const LoadMeetingDraftUseCase(this.repository);

  Future<MeetingDraft?> call() => repository.load();
}
