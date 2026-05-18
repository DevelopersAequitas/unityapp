import '../entities/collaboration_type.dart';
import '../repositories/collaborations_repository.dart';

class GetCollaborationTypesUseCase {
  final CollaborationsRepository repository;

  GetCollaborationTypesUseCase(this.repository);

  Future<List<CollaborationType>> call() {
    return repository.getCollaborationTypes();
  }
}
