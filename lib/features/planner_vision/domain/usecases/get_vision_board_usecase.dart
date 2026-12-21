import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class GetVisionBoardUseCase {
  final PlannerVisionRepository repository;

  const GetVisionBoardUseCase(this.repository);

  Future<VisionBoardEntity> call() => repository.getBoard();
}
