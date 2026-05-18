import 'package:equatable/equatable.dart';
import '../../domain/entities/collaboration.dart';
import '../../domain/entities/collaboration_type.dart';
import '../../domain/entities/industry.dart';

abstract class CollaborationsState extends Equatable {
  const CollaborationsState();

  @override
  List<Object?> get props => [];
}

class CollaborationsInitial extends CollaborationsState {}

class CollaborationsLoading extends CollaborationsState {}

class CollaborationsDataLoaded extends CollaborationsState {
  final List<IndustryParent> industries;
  final List<CollaborationType> collaborationTypes;

  const CollaborationsDataLoaded({
    required this.industries,
    required this.collaborationTypes,
  });

  @override
  List<Object?> get props => [industries, collaborationTypes];
}

class CollaborationsSubmitting extends CollaborationsDataLoaded {
  const CollaborationsSubmitting({
    required super.industries,
    required super.collaborationTypes,
  });
}

class CollaborationSubmitted extends CollaborationsState {}

class CollaborationHistoryLoaded extends CollaborationsState {
  final List<Collaboration> collaborations;

  const CollaborationHistoryLoaded({
    required this.collaborations,
  });

  @override
  List<Object?> get props => [collaborations];
}

class CollaborationSuccess extends CollaborationsState {
  final String message;

  const CollaborationSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class CollaborationsError extends CollaborationsState {
  final String message;

  const CollaborationsError(this.message);

  @override
  List<Object?> get props => [message];
}
