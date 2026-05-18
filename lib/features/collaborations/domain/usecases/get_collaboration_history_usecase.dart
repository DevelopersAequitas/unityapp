import '../entities/collaboration.dart';
import '../repositories/collaborations_repository.dart';

class GetCollaborationHistoryUseCase {
  final CollaborationsRepository repository;

  GetCollaborationHistoryUseCase(this.repository);

  Future<List<Collaboration>> call() {
    return repository.getCollaborationHistory();
  }
}
