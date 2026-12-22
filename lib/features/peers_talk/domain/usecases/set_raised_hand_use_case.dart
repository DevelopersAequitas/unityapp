import '../repositories/raised_hands_repository.dart';

class SetRaisedHandUseCase {
  const SetRaisedHandUseCase(this._repository);
  final RaisedHandsRepository _repository;

  Future<void> call(bool raised) => _repository.setRaised(raised);
}
