import '../../domain/entities/circle_entity.dart';
import '../../domain/repositories/circle_repository.dart';
import '../datasources/circle_remote_data_source.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_join/data/models/circle_category_model.dart';
import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';
import '../models/circle_member_model.dart';

class CircleRepositoryImpl implements CircleRepository {
  final CircleRemoteDataSource remoteDataSource;

  CircleRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<CircleEntity>> getMyCircles() async {
    return await remoteDataSource.getMyCircles();
  }

  @override
  Future<List<CircleJoinRequestEntity>> getMyJoinRequests() async {
    return await remoteDataSource.getMyJoinRequests();
  }

  @override
  Future<List<CircleEntity>> getAllCircles() async {
    return await remoteDataSource.getAllCircles();
  }

  @override
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    int? level4CategoryId,
  }) async {
    return await remoteDataSource.submitJoinRequest(
      circleId: circleId,
      reasonForJoining: reasonForJoining,
      level4CategoryId: level4CategoryId,
    );
  }

  @override
  Future<List<CircleCategoryEntity>> getAvailableCategories(
    String circleId,
  ) async {
    final list = await remoteDataSource.getAvailableCategories(circleId);
    return list.map((json) => CircleCategoryModel.fromJson(json)).toList();
  }

  @override
  Future<List<CircleCategoryEntity>> getSubCategories(int categoryId) async {
    final list = await remoteDataSource.getSubCategories(categoryId);
    return list.map((json) {
      final model = CircleCategoryModel.fromJson(json);
      // Force level 4 if the API returned them under level4_categories or as direct sub-categories of a main category
      if (model.level == 0) {
        return CircleCategoryModel(
          id: model.id,
          name: model.name,
          slug: model.slug,
          circleKey: model.circleKey,
          level: 4,
          children: model.children,
        );
      }
      return model as CircleCategoryEntity;
    }).toList();
  }

  @override
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId) async {
    final list = await remoteDataSource.getCircleMembers(circleId);
    return list.map((json) => CircleMemberModel.fromJson(json)).toList();
  }
}
