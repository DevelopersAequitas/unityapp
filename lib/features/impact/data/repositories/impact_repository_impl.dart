import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/data/datasources/impact_remote_data_source.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class ImpactRepositoryImpl implements ImpactRepository {
  final ImpactRemoteDataSource remoteDataSource;

  ImpactRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ImpactMember>> getImpactLeaderboard() async {
    return await remoteDataSource.getImpactLeaderboard();
  }

  @override
  Future<List<ImpactHistory>> getImpactHistory() async {
    return await remoteDataSource.getImpactHistory();
  }

  @override
  Future<ImpactScriptModel> getMonthlyImpactScript() async {
    return await remoteDataSource.getMonthlyImpactScript();
  }
}
