import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';

abstract class ImpactRepository {
  Future<List<ImpactMember>> getImpactLeaderboard();
  Future<List<ImpactHistory>> getImpactHistory();
}
