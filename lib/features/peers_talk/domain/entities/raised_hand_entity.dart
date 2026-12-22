import 'package:equatable/equatable.dart';

class RaisedHandEntity extends Equatable {
  const RaisedHandEntity({
    required this.id,
    required this.userId,
    required this.displayName,
    this.photoUrl,
  });

  final String id;
  final String userId;
  final String displayName;
  final String? photoUrl;

  @override
  List<Object?> get props => [id, userId, displayName, photoUrl];
}

class RaisedHandsSnapshotEntity extends Equatable {
  const RaisedHandsSnapshotEntity({
    this.raisedUserIds = const {},
    this.pendingHands = const [],
    this.isRaised = false,
    this.ownUserId,
  });

  final Set<String> raisedUserIds;
  final List<RaisedHandEntity> pendingHands;
  final bool isRaised;
  final String? ownUserId;

  @override
  List<Object?> get props => [raisedUserIds, pendingHands, isRaised, ownUserId];
}
