import '../entities/discussion_session_entity.dart';

abstract class DiscussionSessionRepository {
  ActiveDiscussionEntity get active;
  Future<void> enter(String roomId, {required bool start});
  void minimize();

  /// Sends direct messages and returns how many failed.
  Future<int> messageGuests(
    String roomId, {
    required bool live,
    required Set<String> guestIds,
  });
}
