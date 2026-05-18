import '../repositories/collaborations_repository.dart';

class AcceptCollaborationUseCase {
  final CollaborationsRepository repository;

  AcceptCollaborationUseCase(this.repository);

  Future<void> call(String collaborationId) {
    return repository.acceptCollaboration(collaborationId);
  }
}
