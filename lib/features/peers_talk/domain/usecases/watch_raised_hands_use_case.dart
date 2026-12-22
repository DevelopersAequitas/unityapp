import '../entities/raised_hand_entity.dart';
import '../repositories/raised_hands_repository.dart';

class WatchRaisedHandsUseCase {
  const WatchRaisedHandsUseCase(this._repository);
  final RaisedHandsRepository _repository;

  Stream<RaisedHandsSnapshotEntity> call() => _repository.watch();
}
