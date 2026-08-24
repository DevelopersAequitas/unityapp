import '../../domain/entities/mentor_submission.dart';

class MentorState {
  final bool isLoadingHistory;
  final bool isSubmitting;
  final bool submissionSuccess;
  final String? successMessage;
  final String? error;
  final List<MentorSubmission> submissions;

  const MentorState({
    this.isLoadingHistory = false,
    this.isSubmitting = false,
    this.submissionSuccess = false,
    this.successMessage,
    this.error,
    this.submissions = const [],
  });

  MentorState copyWith({
    bool? isLoadingHistory,
    bool? isSubmitting,
    bool? submissionSuccess,
    String? successMessage,
    String? error,
    List<MentorSubmission>? submissions,
  }) {
    return MentorState(
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      successMessage: successMessage,
      error: error,
      submissions: submissions ?? this.submissions,
    );
  }
}
