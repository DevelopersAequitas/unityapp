import 'package:equatable/equatable.dart';
import '../../domain/entities/requirement.dart';

abstract class RequirementState extends Equatable {
  const RequirementState();

  @override
  List<Object?> get props => [];
}

class RequirementInitial extends RequirementState {}

class RequirementLoading extends RequirementState {}

class IncompletedRequirementsLoaded extends RequirementState {
  final List<Requirement> requirements;
  const IncompletedRequirementsLoaded(this.requirements);

  @override
  List<Object?> get props => [requirements];
}

class MyRequirementsLoaded extends RequirementState {
  final List<Requirement> requirements;
  const MyRequirementsLoaded(this.requirements);

  @override
  List<Object?> get props => [requirements];
}

class RequirementError extends RequirementState {
  final String message;
  const RequirementError(this.message);

  @override
  List<Object?> get props => [message];
}

class RequirementSuccess extends RequirementState {
  final String message;
  const RequirementSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class RequirementDetailLoaded extends RequirementState {
  final Requirement requirement;
  const RequirementDetailLoaded(this.requirement);

  @override
  List<Object?> get props => [requirement];
}
