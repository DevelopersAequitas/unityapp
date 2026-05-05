import '../../domain/entities/circle_details_entity.dart';
import '../../domain/repositories/circle_details_repository.dart';
import '../datasources/circle_details_remote_data_source.dart';

class CircleDetailsRepositoryImpl implements CircleDetailsRepository {
  final CircleDetailsRemoteDataSource remoteDataSource;
  CircleDetailsRepositoryImpl(this.remoteDataSource);

  @override
  Future<CircleDetailsEntity> getCircleDetails(String circleId) async {
    return await remoteDataSource.fetchCircleDetails(circleId);
  }

  @override
  Future<List<CircleMemberEntity>> getCircleMembers(String circleId) async {
    return await remoteDataSource.fetchCircleMembers(circleId);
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

