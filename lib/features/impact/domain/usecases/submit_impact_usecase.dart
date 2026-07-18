import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class SubmitImpactUseCase {
  final ImpactRepository repository;

  SubmitImpactUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    return await repository.submitImpact(
      dateIso: dateIso,
      action: action,
      impactedPeerId: impactedPeerId,
      storyToShare: storyToShare,
      additionalRemarks: additionalRemarks,
    );
  }
}
