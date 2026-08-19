import 'package:unity/features/highlights/domain/entities/leadership_certification_result_entity.dart';
import 'package:unity/features/highlights/domain/repositories/leadership_certification_repository.dart';

class SubmitLeadershipCertificationUseCase {
  final LeadershipCertificationRepository repository;

  SubmitLeadershipCertificationUseCase(this.repository);

  Future<LeadershipCertificationResultEntity> call({
    required String fullName,
    required String businessName,
    required String email,
    required String contactNo,
    required Map<String, String> answers,
  }) async {
    return await repository.submitCertification(
      fullName: fullName,
      businessName: businessName,
      email: email,
      contactNo: contactNo,
      answers: answers,
    );
  }
}
