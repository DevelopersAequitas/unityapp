import 'package:unity/features/circle_join/domain/entities/circle_category.dart';

abstract class CircleJoinRepository {
  Future<List<CircleCategoryEntity>> getAvailableCategories(String circleId);
  Future<List<CircleCategoryEntity>> getSubCategories(int categoryId);
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    int? level4CategoryId,
  });
}
