import '../entities/circle_entity.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';

abstract class CircleRepository {
  Future<List<CircleEntity>> getMyCircles();
  Future<List<CircleJoinRequestEntity>> getMyJoinRequests();
  Future<List<CircleEntity>> getAllCircles();
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    dynamic level4CategoryId,
    bool isOtherCategory = false,
    String? otherCategoryName,
  });
  Future<List<CircleCategoryEntity>> getAvailableCategories(String circleId);
  Future<List<CircleCategoryEntity>> getSubCategories(int categoryId);
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId);
}
