import 'package:equatable/equatable.dart';
import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';

abstract class LeadershipFormState extends Equatable {
  const LeadershipFormState();
  @override
  List<Object?> get props => [];
}

class LeadershipFormInitial extends LeadershipFormState {}
class LeadershipFormLoading extends LeadershipFormState {}
class LeadershipFormLoaded extends LeadershipFormState {
  final List<LeadershipFormSubmission> submissions;
  const LeadershipFormLoaded(this.submissions);
  @override
  List<Object?> get props => [submissions];
}
class LeadershipFormError extends LeadershipFormState {
  final String message;
  const LeadershipFormError(this.message);
  @override
  List<Object?> get props => [message];
}

abstract class LeadershipFormEvent extends Equatable {
  const LeadershipFormEvent();
  @override
  List<Object?> get props => [];
}
class LoadLeadershipFormHistory extends LeadershipFormEvent {}
