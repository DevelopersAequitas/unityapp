import 'package:equatable/equatable.dart';
import '../../domain/entities/raised_hand_entity.dart';

enum RaisedHandsStatus { initial, loading, success, error }

class RaisedHandsState extends Equatable {
  const RaisedHandsState({
    this.status = RaisedHandsStatus.initial,
    this.snapshot = const RaisedHandsSnapshotEntity(),
    this.workingRequestIds = const {},
    this.errorMessage,
  });

  final RaisedHandsStatus status;
  final RaisedHandsSnapshotEntity snapshot;
  final Set<String> workingRequestIds;
  final String? errorMessage;

  RaisedHandsState copyWith({
    RaisedHandsStatus? status,
    RaisedHandsSnapshotEntity? snapshot,
    Set<String>? workingRequestIds,
    String? errorMessage,
    bool clearError = false,
  }) => RaisedHandsState(
    status: status ?? this.status,
    snapshot: snapshot ?? this.snapshot,
    workingRequestIds: workingRequestIds ?? this.workingRequestIds,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
  );

  @override
  List<Object?> get props => [
    status,
    snapshot,
    workingRequestIds,
    errorMessage,
  ];
}
