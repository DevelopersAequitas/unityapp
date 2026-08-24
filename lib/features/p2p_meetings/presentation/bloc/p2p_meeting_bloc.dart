import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/app_environment.dart';
import '../../domain/usecases/get_p2p_meetings_usecase.dart';
import '../../domain/usecases/submit_p2p_meeting_usecase.dart';
import '../../domain/usecases/upload_p2p_meeting_media_usecase.dart';
import '../../domain/usecases/upload_activity_creative_usecase.dart';
import 'p2p_meeting_event.dart';
import 'p2p_meeting_state.dart';

class P2PMeetingBloc extends Bloc<P2PMeetingEvent, P2PMeetingState> {
  final GetP2PMeetingsUseCase getP2PMeetingsUseCase;
  final SubmitP2PMeetingUseCase submitP2PMeetingUseCase;
  final UploadP2PMeetingMediaUseCase uploadP2PMeetingMediaUseCase;
  final UploadActivityCreativeUseCase uploadActivityCreativeUseCase;

  P2PMeetingBloc({
    required this.getP2PMeetingsUseCase,
    required this.submitP2PMeetingUseCase,
    required this.uploadP2PMeetingMediaUseCase,
    required this.uploadActivityCreativeUseCase,
  }) : super(const P2PMeetingState()) {
    on<FetchP2PMeetingsEvent>(_onFetchP2PMeetings);
    on<UploadP2PMeetingMediaEvent>(_onUploadMedia);
    on<SubmitP2PMeetingEvent>(_onSubmitP2PMeeting);
    on<ResetP2PMeetingFormEvent>(_onResetForm);
  }

  Future<void> _onFetchP2PMeetings(
    FetchP2PMeetingsEvent event,
    Emitter<P2PMeetingState> emit,
  ) async {
    final isInitiated = event.filter == 'given';
    if (isInitiated) {
      emit(state.copyWith(isInitiatedLoading: true, error: null));
    } else {
      emit(state.copyWith(isPeerInitiatedLoading: true, error: null));
    }

    try {
      final meetings = await getP2PMeetingsUseCase.execute(
        filter: event.filter,
      );

      // Sort by date (most recent first)
      meetings.sort((a, b) => b.meetingDate.compareTo(a.meetingDate));

      if (isInitiated) {
        emit(
          state.copyWith(
            initiatedMeetings: meetings,
            isInitiatedLoading: false,
          ),
        );
      } else {
        emit(
          state.copyWith(
            peerInitiatedMeetings: meetings,
            isPeerInitiatedLoading: false,
          ),
        );
      }
    } catch (e) {
      if (isInitiated) {
        emit(state.copyWith(isInitiatedLoading: false, error: e.toString()));
      } else {
        emit(
          state.copyWith(isPeerInitiatedLoading: false, error: e.toString()),
        );
      }
    }
  }

  Future<void> _onUploadMedia(
    UploadP2PMeetingMediaEvent event,
    Emitter<P2PMeetingState> emit,
  ) async {
    emit(
      state.copyWith(
        isUploadingMedia: true,
        submissionSuccess: false,
        error: null,
      ),
    );
    try {
      final fileId = await uploadP2PMeetingMediaUseCase.execute(event.file);
      emit(
        state.copyWith(
          isUploadingMedia: false,
          submissionSuccess: false,
          uploadedMediaId: fileId,
          successMessage: 'Media uploaded successfully!',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isUploadingMedia: false,
          submissionSuccess: false,
          error: e.toString(),
        ),
      );
    }
  }

  Future<void> _onSubmitP2PMeeting(
    SubmitP2PMeetingEvent event,
    Emitter<P2PMeetingState> emit,
  ) async {
    emit(
      state.copyWith(isSubmitting: true, submissionSuccess: false, error: null),
    );
    try {
      final response = await submitP2PMeetingUseCase.execute(
        peerUserId: event.peerUserId,
        peerUserName: event.peerUserName,
        meetingDate: event.meetingDate,
        meetingPlace: event.meetingPlace,
        remarks: event.remarks,
        mediaFileIds: event.mediaFileIds,
      );

      // Extract activityId and postId robustly from the response Map
      String? activityId;
      String? postId;

      final dataMap = response['data'];
      if (dataMap is Map<String, dynamic>) {
        activityId =
            dataMap['id']?.toString() ?? dataMap['activity_id']?.toString();
        postId = dataMap['post_id']?.toString();

        final postMap = dataMap['post'];
        if (postId == null && postMap is Map<String, dynamic>) {
          postId = postMap['id']?.toString();
        }
      } else {
        activityId =
            response['id']?.toString() ?? response['activity_id']?.toString();
        postId = response['post_id']?.toString();
      }

      debugPrint(
        '📝 Extracted from submission response: activityId=$activityId, postId=$postId',
      );

      if (AppEnvironment.product == Product.peers &&
          event.creativeImage != null &&
          activityId != null &&
          postId != null) {
        debugPrint('📤 Attempting to upload activity creative card image...');
        await uploadActivityCreativeUseCase.execute(
          activityId: activityId,
          postId: postId,
          creativeImage: event.creativeImage!,
        );
        debugPrint('✅ Completed activity creative upload!');
      }

      emit(
        state.copyWith(
          isSubmitting: false,
          submissionSuccess: true,
          successMessage: 'Meeting submitted successfully!',
          uploadedMediaId: null, // Clear uploaded media on successful submit
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          submissionSuccess: false,
          error: e.toString(),
        ),
      );
    }
  }

  void _onResetForm(
    ResetP2PMeetingFormEvent event,
    Emitter<P2PMeetingState> emit,
  ) {
    emit(
      P2PMeetingState(
        initiatedMeetings: state.initiatedMeetings,
        peerInitiatedMeetings: state.peerInitiatedMeetings,
        isInitiatedLoading: state.isInitiatedLoading,
        isPeerInitiatedLoading: state.isPeerInitiatedLoading,
        isSubmitting: false,
        submissionSuccess: false,
        isUploadingMedia: false,
        uploadedMediaId: null,
        error: null,
        successMessage: null,
      ),
    );
  }
}
