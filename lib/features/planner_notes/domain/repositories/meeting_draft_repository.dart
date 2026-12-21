import '../entities/meeting_draft.dart';

/// Where an unsaved meeting is kept on the phone.
abstract class MeetingDraftRepository {
  /// The draft, with any recording that was cut short by the app closing, or
  /// null when there is nothing to continue.
  Future<MeetingDraft?> load();

  Future<void> save(MeetingDraft draft);

  /// Forgets the draft and deletes its recordings.
  Future<void> clear();

  /// The folder new recordings go in, so they outlive the app being closed.
  Future<String> recordingsFolder();
}
