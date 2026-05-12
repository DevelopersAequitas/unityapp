import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';

abstract class ImpactRepository {
  Future<List<ImpactMember>> getImpactLeaderboard();
  Future<List<ImpactHistory>> getImpactHistory();
  Future<ImpactScriptModel> getMonthlyImpactScript();
}
