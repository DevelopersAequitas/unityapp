import '../entities/circle_entity.dart';
import '../repositories/circle_repository.dart';

class GetAllCirclesUseCase {
  final CircleRepository repository;

  GetAllCirclesUseCase(this.repository);

  Future<List<CircleEntity>> call() async {
    return await repository.getAllCircles();
  }
}
