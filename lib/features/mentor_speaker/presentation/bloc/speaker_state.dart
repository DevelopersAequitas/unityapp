import '../../domain/entities/speaker_submission.dart';

class SpeakerState {
  final bool isLoadingHistory;
  final bool isSubmitting;
  final bool submissionSuccess;
  final String? successMessage;
  final String? error;
  final List<SpeakerSubmission> submissions;

  const SpeakerState({
    this.isLoadingHistory = false,
    this.isSubmitting = false,
    this.submissionSuccess = false,
    this.successMessage,
    this.error,
    this.submissions = const [],
  });

  SpeakerState copyWith({
    bool? isLoadingHistory,
    bool? isSubmitting,
    bool? submissionSuccess,
    String? successMessage,
    String? error,
    List<SpeakerSubmission>? submissions,
  }) {
    return SpeakerState(
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      successMessage: successMessage,
      error: error,
      submissions: submissions ?? this.submissions,
    );
  }
}
