import '../entities/circle_entity.dart';
import '../repositories/circle_repository.dart';

class GetMyJoinRequestsUseCase {
  final CircleRepository repository;

  GetMyJoinRequestsUseCase(this.repository);

  Future<List<CircleJoinRequestEntity>> call() async {
    return await repository.getMyJoinRequests();
  }
}
