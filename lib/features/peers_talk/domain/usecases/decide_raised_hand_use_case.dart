import '../repositories/raised_hands_repository.dart';

class DecideRaisedHandUseCase {
  const DecideRaisedHandUseCase(this._repository);
  final RaisedHandsRepository _repository;

  Future<void> call({required String requestId, required bool approve}) =>
      _repository.decide(requestId: requestId, approve: approve);
}
