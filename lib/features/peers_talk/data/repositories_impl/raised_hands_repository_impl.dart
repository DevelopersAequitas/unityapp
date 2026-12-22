import '../../domain/entities/raised_hand_entity.dart';
import '../../domain/repositories/raised_hands_repository.dart';
import '../datasources/raised_hands_data_source.dart';

class RaisedHandsRepositoryImpl implements RaisedHandsRepository {
  const RaisedHandsRepositoryImpl(this._dataSource);
  final RaisedHandsDataSource _dataSource;

  @override
  Stream<RaisedHandsSnapshotEntity> watch() => _dataSource.watch().map(
    (model) => RaisedHandsSnapshotEntity(
      raisedUserIds: model.raisedUserIds,
      pendingHands: model.pendingHands
          .map((hand) => hand.toEntity())
          .toList(growable: false),
      isRaised: model.isRaised,
      ownUserId: model.ownUserId,
      approvedUserIds: model.approvedUserIds,
    ),
  );

  @override
  Future<void> setRaised(bool raised) => _dataSource.setRaised(raised);

  @override
  Future<void> decide({required String requestId, required bool approve}) =>
      _dataSource.decide(requestId: requestId, approve: approve);
}
