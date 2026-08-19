import 'package:equatable/equatable.dart';

abstract class EntrepreneurCertificationEvent extends Equatable {
  const EntrepreneurCertificationEvent();

  @override
  List<Object?> get props => [];
}

class LoadCertificationQuestionsEvent extends EntrepreneurCertificationEvent {
  const LoadCertificationQuestionsEvent();
}

class AnswerQuestionEvent extends EntrepreneurCertificationEvent {
  final String field;
  final String answer;

  const AnswerQuestionEvent({required this.field, required this.answer});

  @override
  List<Object?> get props => [field, answer];
}

class ChangePageEvent extends EntrepreneurCertificationEvent {
  final int pageIndex;

  const ChangePageEvent(this.pageIndex);

  @override
  List<Object?> get props => [pageIndex];
}

class SubmitCertificationEvent extends EntrepreneurCertificationEvent {
  final String fullName;
  final String businessName;
  final String email;
  final String contactNo;

  const SubmitCertificationEvent({
    required this.fullName,
    required this.businessName,
    required this.email,
    required this.contactNo,
  });

  @override
  List<Object?> get props => [fullName, businessName, email, contactNo];
}
