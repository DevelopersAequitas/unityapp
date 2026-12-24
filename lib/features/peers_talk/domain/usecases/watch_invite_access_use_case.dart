import '../entities/discussion_session_entity.dart';
import '../repositories/live_invites_repository.dart';

class WatchInviteAccessUseCase {
  const WatchInviteAccessUseCase(this._repository);
  final LiveInvitesRepository _repository;

  Stream<DiscussionInviteAccessEntity> call() => _repository.watchAccess();
}
