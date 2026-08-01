import 'package:unity/models/event_model.dart';
import '../entities/circle_details_entity.dart';
import '../repositories/circle_details_repository.dart';

class GetCircleDetailsUseCase {
  final CircleDetailsRepository repository;
  GetCircleDetailsUseCase(this.repository);

  Future<CircleDetailsEntity> call(String circleId) async {
    return await repository.getCircleDetails(circleId);
  }
}

class GetCircleMembersUseCase {
  final CircleDetailsRepository repository;
  GetCircleMembersUseCase(this.repository);

  Future<List<CircleMemberEntity>> call(String circleId) async {
    return await repository.getCircleMembers(circleId);
  }
}

class CheckJoinRequestUseCase {
  final CircleDetailsRepository repository;
  CheckJoinRequestUseCase(this.repository);

  Future<bool> call(String circleId) async {
    return await repository.hasActiveJoinRequest(circleId);
  }
}

class GetCirclePastEventsUseCase {
  final CircleDetailsRepository repository;
  GetCirclePastEventsUseCase(this.repository);

  Future<List<EventModel>> call(String circleId) async {
    return await repository.getCirclePastEvents(circleId);
  }
}

