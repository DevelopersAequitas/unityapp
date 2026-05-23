import 'package:equatable/equatable.dart';
import '../../domain/entities/p2p_meeting.dart';

class P2PMeetingState extends Equatable {
  final List<P2PMeeting> initiatedMeetings;
  final List<P2PMeeting> peerInitiatedMeetings;
  final bool isInitiatedLoading;
  final bool isPeerInitiatedLoading;
  final bool isSubmitting;
  final bool submissionSuccess;
  final bool isUploadingMedia;
  final String? uploadedMediaId;
  final String? error;
  final String? successMessage;

  const P2PMeetingState({
    this.initiatedMeetings = const [],
    this.peerInitiatedMeetings = const [],
    this.isInitiatedLoading = false,
    this.isPeerInitiatedLoading = false,
    this.isSubmitting = false,
    this.submissionSuccess = false,
    this.isUploadingMedia = false,
    this.uploadedMediaId,
    this.error,
    this.successMessage,
  });

  P2PMeetingState copyWith({
    List<P2PMeeting>? initiatedMeetings,
    List<P2PMeeting>? peerInitiatedMeetings,
    bool? isInitiatedLoading,
    bool? isPeerInitiatedLoading,
    bool? isSubmitting,
    bool? submissionSuccess,
    bool? isUploadingMedia,
    String? uploadedMediaId,
    String? error,
    String? successMessage,
  }) {
    return P2PMeetingState(
      initiatedMeetings: initiatedMeetings ?? this.initiatedMeetings,
      peerInitiatedMeetings: peerInitiatedMeetings ?? this.peerInitiatedMeetings,
      isInitiatedLoading: isInitiatedLoading ?? this.isInitiatedLoading,
      isPeerInitiatedLoading: isPeerInitiatedLoading ?? this.isPeerInitiatedLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submissionSuccess: submissionSuccess ?? this.submissionSuccess,
      isUploadingMedia: isUploadingMedia ?? this.isUploadingMedia,
      uploadedMediaId: uploadedMediaId ?? this.uploadedMediaId,
      error: error,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        initiatedMeetings,
        peerInitiatedMeetings,
        isInitiatedLoading,
        isPeerInitiatedLoading,
        isSubmitting,
        submissionSuccess,
        isUploadingMedia,
        uploadedMediaId,
        error,
        successMessage,
      ];
}
