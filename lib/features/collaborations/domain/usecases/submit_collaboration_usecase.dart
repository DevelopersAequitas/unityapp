import '../entities/collaboration_params.dart';
import '../repositories/collaborations_repository.dart';

class SubmitCollaborationUseCase {
  final CollaborationsRepository repository;

  SubmitCollaborationUseCase(this.repository);

  Future<void> call(CollaborationParams params) {
    return repository.submitCollaboration(params);
  }
}
