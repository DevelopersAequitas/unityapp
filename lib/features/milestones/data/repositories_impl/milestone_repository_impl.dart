import '../../domain/entities/milestone_entity.dart';
import '../../domain/repositories/milestone_repository.dart';
import '../datasources/milestone_remote_data_source.dart';

class MilestoneRepositoryImpl implements MilestoneRepository {
  final MilestoneRemoteDataSource remoteDataSource;

  MilestoneRepositoryImpl({required this.remoteDataSource});

  @override
  Future<LatestMilestoneEntity> getLatestMilestone(String userId) async {
    final model = await remoteDataSource.getLatestMilestone(userId);
    return model.toEntity();
  }

  @override
  Future<List<MilestoneItemEntity>> getMilestoneHistory(String userId) async {
    final models = await remoteDataSource.getMilestoneHistory(userId);
    return models.map((m) => m.toEntity()).toList();
  }
}
