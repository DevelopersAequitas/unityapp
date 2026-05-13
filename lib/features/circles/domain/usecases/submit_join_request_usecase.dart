import '../repositories/circle_repository.dart';

class SubmitJoinRequestUseCase {
  final CircleRepository repository;

  SubmitJoinRequestUseCase(this.repository);

  Future<String?> call({
    required String circleId,
    required String reasonForJoining,
    int? level4CategoryId,
  }) async {
    return await repository.submitJoinRequest(
      circleId: circleId,
      reasonForJoining: reasonForJoining,
      level4CategoryId: level4CategoryId,
    );
  }
}
