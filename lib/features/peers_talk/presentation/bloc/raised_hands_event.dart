import 'package:equatable/equatable.dart';
import '../../domain/entities/raised_hand_entity.dart';

abstract class RaisedHandsEvent extends Equatable {
  const RaisedHandsEvent();
  @override
  List<Object?> get props => [];
}

final class RaisedHandsStarted extends RaisedHandsEvent {
  const RaisedHandsStarted();
}

final class RaisedHandSetRequested extends RaisedHandsEvent {
  const RaisedHandSetRequested(this.raised);
  final bool raised;
  @override
  List<Object?> get props => [raised];
}

final class RaisedHandDecisionRequested extends RaisedHandsEvent {
  const RaisedHandDecisionRequested({
    required this.requestId,
    required this.approve,
  });
  final String requestId;
  final bool approve;
  @override
  List<Object?> get props => [requestId, approve];
}

final class RaisedHandsSnapshotReceived extends RaisedHandsEvent {
  const RaisedHandsSnapshotReceived(this.snapshot);
  final RaisedHandsSnapshotEntity snapshot;
  @override
  List<Object?> get props => [snapshot];
}

final class RaisedHandsSnapshotFailed extends RaisedHandsEvent {
  const RaisedHandsSnapshotFailed(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
