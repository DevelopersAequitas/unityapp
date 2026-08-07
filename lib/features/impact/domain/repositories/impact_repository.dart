import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/data/models/last_month_activity_model.dart';
import 'package:unity/features/impact/domain/entities/my_impacts_response.dart';

abstract class ImpactRepository {
  Future<List<ImpactMember>> getImpactLeaderboard();
  Future<List<ImpactMember>> getCachedImpactLeaderboard();
  Future<void> cacheImpactLeaderboard(List<ImpactMember> members);
  Future<List<ImpactHistory>> getImpactHistory();
  Future<ImpactScriptModel> getMonthlyImpactScript();
  Future<LastMonthActivityModel> getLastMonthActivity();
  Future<List<String>> fetchImpactActions();
  Future<MyImpactsResponse> fetchMyImpacts({required int page});
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  });
}
