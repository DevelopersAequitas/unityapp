import '../../domain/entities/circle_details_entity.dart';
import '../../domain/repositories/circle_details_repository.dart';
import '../datasources/circle_details_remote_data_source.dart';
import '../models/circle_details_model.dart';

class CircleDetailsRepositoryImpl implements CircleDetailsRepository {
  final CircleDetailsRemoteDataSource remoteDataSource;
  CircleDetailsRepositoryImpl(this.remoteDataSource);

  @override
  Future<CircleDetailsEntity> getCircleDetails(String circleId) async {
    final json = await remoteDataSource.fetchCircleDetails(circleId);
    return CircleDetailsModel.fromJson(json);
  }

  @override
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId) async {
    final list = await remoteDataSource.fetchCircleMembers(circleId);
    return list.map((json) => CircleMemberModel.fromJson(json)).toList();
  }

  @override
  Future<bool> hasActiveJoinRequest(String circleId) async {
    final requests = await remoteDataSource.fetchMyJoinRequests();
    for (final item in requests) {
      final String itemCircleId = (item['circle_id'] ?? '').toString();
      if (itemCircleId != circleId) continue;

      final String status = (item['status'] ?? '').toString();
      if (status.toLowerCase().startsWith('pending')) {
        return true;
      }
    }
    return false;
  }
}
