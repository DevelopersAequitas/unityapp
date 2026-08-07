import 'package:unity/models/event_model.dart';
import '../entities/circle_details_entity.dart';
import '../entities/circle_category_status_entity.dart';

abstract class CircleDetailsRepository {
  Future<CircleDetailsEntity> getCircleDetails(String circleId);
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId);
  Future<bool> hasActiveJoinRequest(String circleId);
  Future<List<EventModel>> getCirclePastEvents(String circleId);
  Future<List<ClosedCategoryEntity>> getClosedCategories(String circleId);
  Future<List<OpenCategoryNodeEntity>> getOpenCategories(String circleId);
}

