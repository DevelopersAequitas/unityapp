import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_join/domain/entities/join_request_status.dart';
import 'package:unity/core/utils/result.dart';

abstract class CircleJoinRepository {
  Future<List<CircleCategoryEntity>> getAvailableCategories(String circleId);
  Future<List<CircleCategoryEntity>> getSubCategories(int categoryId);
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    int? level4CategoryId,
    int? categoryId,
  });

  Future<Result<String>> createJoinRequest({
    required String circleId,
    required int categoryId,
  });

  Future<Result<JoinRequestStatusEntity>> getJoinRequestStatus(String requestId);
}
