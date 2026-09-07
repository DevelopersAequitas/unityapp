import 'package:equatable/equatable.dart';
import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/entities/leadership_certification_result_entity.dart';

enum LeadershipCertificationStatus {
  initial,
  loadingQuestions,
  ready,
  submitting,
  success,
  error,
}

class LeadershipCertificationState extends Equatable {
  final LeadershipCertificationStatus status;
  final List<CertificationQuestionEntity> questions;
  final Map<String, String> answers;
  final int currentPage;
  final LeadershipCertificationResultEntity? result;
  final String? errorMessage;
  final bool isEligible;
  final String? ineligibilityReason;

  const LeadershipCertificationState({
    this.status = LeadershipCertificationStatus.initial,
    this.questions = const [],
    this.answers = const {},
    this.currentPage = 0,
    this.result,
    this.errorMessage,
    this.isEligible = true,
    this.ineligibilityReason,
  });

  int get answeredCount => answers.values.where((v) => v.isNotEmpty).length;
  double get progress =>
      questions.isEmpty ? 0.0 : (answeredCount / questions.length).clamp(0.0, 1.0);

  bool get isSubmitting => status == LeadershipCertificationStatus.submitting;
  bool get isLoadingQuestions =>
      status == LeadershipCertificationStatus.loadingQuestions;

  LeadershipCertificationState copyWith({
    LeadershipCertificationStatus? status,
    List<CertificationQuestionEntity>? questions,
    Map<String, String>? answers,
    int? currentPage,
    LeadershipCertificationResultEntity? result,
    String? errorMessage,
    bool? isEligible,
    String? ineligibilityReason,
  }) {
    return LeadershipCertificationState(
      status: status ?? this.status,
      questions: questions ?? this.questions,
      answers: answers ?? this.answers,
      currentPage: currentPage ?? this.currentPage,
      result: result ?? this.result,
      errorMessage: errorMessage,
      isEligible: isEligible ?? this.isEligible,
      ineligibilityReason: ineligibilityReason ?? this.ineligibilityReason,
    );
  }

  @override
  List<Object?> get props => [
        status,
        questions,
        answers,
        currentPage,
        result,
        errorMessage,
        isEligible,
        ineligibilityReason,
      ];
}
