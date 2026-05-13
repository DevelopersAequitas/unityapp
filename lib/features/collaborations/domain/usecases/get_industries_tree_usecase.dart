import '../entities/industry.dart';
import '../repositories/collaborations_repository.dart';

class GetIndustriesTreeUseCase {
  final CollaborationsRepository repository;

  GetIndustriesTreeUseCase(this.repository);

  Future<List<IndustryParent>> call() {
    return repository.getIndustriesTree();
  }
}
