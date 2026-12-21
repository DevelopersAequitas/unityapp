import '../entities/meeting_draft.dart';
import '../repositories/meeting_draft_repository.dart';

class SaveMeetingDraftUseCase {
  final MeetingDraftRepository repository;

  const SaveMeetingDraftUseCase(this.repository);

  Future<void> call(MeetingDraft draft) => repository.save(draft);
}
