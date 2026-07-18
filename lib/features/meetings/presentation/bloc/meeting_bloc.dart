import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/meeting_usecases.dart';
import 'meeting_event.dart';
import 'meeting_state.dart';

class MeetingBloc extends Bloc<MeetingEvent, MeetingState> {
  final GetSentMeetingsUseCase getSentMeetingsUseCase;
  final GetPendingMeetingsUseCase getPendingMeetingsUseCase;
  final GetMeetingHistoryUseCase getMeetingHistoryUseCase;
  final AcceptMeetingUseCase acceptMeetingUseCase;
  final RejectMeetingUseCase rejectMeetingUseCase;
  final RescheduleMeetingUseCase rescheduleMeetingUseCase;
  final ApproveRescheduleUseCase approveRescheduleUseCase;
  final RejectRescheduleUseCase rejectRescheduleUseCase;
  final CreateMeetingUseCase createMeetingUseCase;

  MeetingBloc({
    required this.getSentMeetingsUseCase,
    required this.getPendingMeetingsUseCase,
    required this.getMeetingHistoryUseCase,
    required this.acceptMeetingUseCase,
    required this.rejectMeetingUseCase,
    required this.rescheduleMeetingUseCase,
    required this.approveRescheduleUseCase,
    required this.rejectRescheduleUseCase,
    required this.createMeetingUseCase,
  }) : super(const MeetingState()) {
    on<FetchSentMeetingsEvent>(_onFetchSentMeetings);
    on<FetchPendingMeetingsEvent>(_onFetchPendingMeetings);
    on<FetchMeetingHistoryEvent>(_onFetchMeetingHistory);
    on<AcceptMeetingEvent>(_onAcceptMeeting);
    on<RejectMeetingEvent>(_onRejectMeeting);
    on<RescheduleMeetingEvent>(_onRescheduleMeeting);
    on<ApproveMeetingRescheduleEvent>(_onApproveReschedule);
    on<RejectMeetingRescheduleEvent>(_onRejectReschedule);
    on<CreateMeetingRequestEvent>(_onCreateMeetingRequest);
    on<RemoveMeetingFromListEvent>(_onRemoveMeetingFromList);
  }

  Future<void> _onFetchSentMeetings(FetchSentMeetingsEvent event, Emitter<MeetingState> emit) async {
    final isRefresh = event.page == 1;
    emit(state.copyWith(isSentLoading: true, error: null));
    try {
      final meetings = await getSentMeetingsUseCase.execute(page: event.page);
      final newList = isRefresh ? meetings : [...state.sentMeetings, ...meetings];
      emit(state.copyWith(
        sentMeetings: newList,
        isSentLoading: false,
        hasMoreSent: meetings.length >= 20,
      ));
    } catch (e) {
      emit(state.copyWith(isSentLoading: false, error: e.toString()));
    }
  }

  Future<void> _onFetchPendingMeetings(FetchPendingMeetingsEvent event, Emitter<MeetingState> emit) async {
    final isRefresh = event.page == 1;
    emit(state.copyWith(isPendingLoading: true, error: null));
    try {
      final meetings = await getPendingMeetingsUseCase.execute(page: event.page);
      final newList = isRefresh ? meetings : [...state.pendingMeetings, ...meetings];
      emit(state.copyWith(
        pendingMeetings: newList,
        isPendingLoading: false,
        hasMorePending: meetings.length >= 20,
      ));
    } catch (e) {
      emit(state.copyWith(isPendingLoading: false, error: e.toString()));
    }
  }

  Future<void> _onFetchMeetingHistory(FetchMeetingHistoryEvent event, Emitter<MeetingState> emit) async {
    emit(state.copyWith(isHistoryLoading: true, error: null));
    try {
      final meetings = await getMeetingHistoryUseCase.execute();
      emit(state.copyWith(
        historyMeetings: meetings,
        isHistoryLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(isHistoryLoading: false, error: e.toString()));
    }
  }

  Future<void> _onAcceptMeeting(AcceptMeetingEvent event, Emitter<MeetingState> emit) async {
    try {
      await acceptMeetingUseCase.execute(event.id);
      emit(state.copyWith(successMessage: 'Meeting accepted successfully'));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onRejectMeeting(RejectMeetingEvent event, Emitter<MeetingState> emit) async {
    try {
      await rejectMeetingUseCase.execute(event.id);
      emit(state.copyWith(successMessage: 'Meeting rejected successfully'));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  /// User B proposes a new date/time — calls POST /p2p-meeting-requests/{id}/reschedule
  Future<void> _onRescheduleMeeting(
    RescheduleMeetingEvent event,
    Emitter<MeetingState> emit,
  ) async {
    try {
      await rescheduleMeetingUseCase.execute(
        event.meetingId,
        event.newScheduledAt,
        event.newPlace,
        event.reason,
      );
      emit(state.copyWith(successMessage: 'Meeting reschedule proposal sent successfully'));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onApproveReschedule(
    ApproveMeetingRescheduleEvent event,
    Emitter<MeetingState> emit,
  ) async {
    try {
      await approveRescheduleUseCase.execute(event.rescheduleRequestId);
      emit(state.copyWith(successMessage: 'Meeting reschedule request approved successfully'));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onRejectReschedule(
    RejectMeetingRescheduleEvent event,
    Emitter<MeetingState> emit,
  ) async {
    try {
      await rejectRescheduleUseCase.execute(event.rescheduleRequestId);
      emit(state.copyWith(successMessage: 'Meeting reschedule request declined successfully'));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onCreateMeetingRequest(CreateMeetingRequestEvent event, Emitter<MeetingState> emit) async {
    emit(state.copyWith(isSentLoading: true, error: null));
    try {
      await createMeetingUseCase.execute(
        requesteeId: event.requesteeId,
        scheduledAt: event.scheduledAt,
        place: event.place,
        message: event.message,
      );
      emit(state.copyWith(
        isSentLoading: false,
        successMessage: 'Meeting request sent successfully',
      ));
    } catch (e) {
      emit(state.copyWith(isSentLoading: false, error: e.toString()));
    }
  }

  /// Immediately removes the meeting card from the local list so the user
  /// doesn't see it anymore after logging it as completed.
  void _onRemoveMeetingFromList(
    RemoveMeetingFromListEvent event,
    Emitter<MeetingState> emit,
  ) {
    emit(
      state.copyWith(
        sentMeetings: state.sentMeetings
            .where((m) => m.id != event.meetingId)
            .toList(),
        pendingMeetings: state.pendingMeetings
            .where((m) => m.id != event.meetingId)
            .toList(),
      ),
    );
  }
}
