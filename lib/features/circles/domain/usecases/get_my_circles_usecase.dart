import '../entities/circle_entity.dart';
import '../repositories/circle_repository.dart';

class GetMyCirclesUseCase {
  final CircleRepository repository;

  GetMyCirclesUseCase(this.repository);

  Future<List<CircleEntity>> call() async {
    return await repository.getMyCircles();
  }
}
