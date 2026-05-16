import 'package:equatable/equatable.dart';
import '../../domain/entities/collaboration_params.dart';

abstract class CollaborationsEvent extends Equatable {
  const CollaborationsEvent();

  @override
  List<Object?> get props => [];
}

class LoadCollaborationsInitialData extends CollaborationsEvent {}

class SubmitCollaborationEvent extends CollaborationsEvent {
  final CollaborationParams params;

  const SubmitCollaborationEvent(this.params);

  @override
  List<Object?> get props => [params];
}

class FetchCollaborationHistoryEvent extends CollaborationsEvent {
  const FetchCollaborationHistoryEvent();
}

class AcceptCollaborationEvent extends CollaborationsEvent {
  final String collaborationId;

  const AcceptCollaborationEvent(this.collaborationId);

  @override
  List<Object?> get props => [collaborationId];
}
