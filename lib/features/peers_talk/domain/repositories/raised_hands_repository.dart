import '../entities/raised_hand_entity.dart';

abstract class RaisedHandsRepository {
  Stream<RaisedHandsSnapshotEntity> watch();
  Future<void> setRaised(bool raised);
  Future<void> decide({required String requestId, required bool approve});
}
