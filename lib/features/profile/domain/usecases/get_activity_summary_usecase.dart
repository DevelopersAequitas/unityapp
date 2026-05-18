import 'package:unity/features/profile/domain/entities/activity_summary_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetActivitySummaryUseCase {
  final ProfileRepository repository;

  GetActivitySummaryUseCase(this.repository);

  Future<ActivitySummaryEntity> call(String userId) async {
    return await repository.getActivitySummary(userId);
  }
}
