import 'package:unity/features/impact/data/models/last_month_activity_model.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/data/datasources/impact_remote_data_source.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/entities/my_impacts_response.dart';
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

  @override
  Future<LastMonthActivityModel> getLastMonthActivity() async {
    return await remoteDataSource.getLastMonthActivity();
  }

  @override
  Future<List<String>> fetchImpactActions() async {
    return await remoteDataSource.fetchImpactActions();
  }

  @override
  Future<MyImpactsResponse> fetchMyImpacts({required int page}) async {
    return await remoteDataSource.fetchMyImpacts(page: page);
  }

  @override
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    return await remoteDataSource.submitImpact(
      dateIso: dateIso,
      action: action,
      impactedPeerId: impactedPeerId,
      storyToShare: storyToShare,
      additionalRemarks: additionalRemarks,
    );
  }
}
