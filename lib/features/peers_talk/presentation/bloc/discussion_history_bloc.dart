import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/usecases/get_discussion_history_use_case.dart';
import '../../domain/usecases/get_history_attendee_use_case.dart';
import 'discussion_history_event.dart';
import 'discussion_history_state.dart';

class DiscussionHistoryBloc
    extends Bloc<DiscussionHistoryEvent, DiscussionHistoryState> {
  DiscussionHistoryBloc({
    required GetDiscussionHistoryUseCase getHistory,
    required GetHistoryAttendeeUseCase getAttendee,
  }) : _getHistory = getHistory,
       _getAttendee = getAttendee,
       super(const DiscussionHistoryState()) {
    on<DiscussionHistoryPageRequested>(_onPageRequested);
    on<HistoryAttendeeRequested>(_onAttendeeRequested);
  }

  final GetDiscussionHistoryUseCase _getHistory;
  final GetHistoryAttendeeUseCase _getAttendee;

  Future<void> _onPageRequested(
    DiscussionHistoryPageRequested event,
    Emitter<DiscussionHistoryState> emit,
  ) async {
    if (state.status == DiscussionHistoryStatus.loading) return;
    emit(
      state.copyWith(status: DiscussionHistoryStatus.loading, clearError: true),
    );
    try {
      final result = await _getHistory(event.page);
      emit(
        state.copyWith(
          status: DiscussionHistoryStatus.success,
          records: result.records,
          page: event.page,
          lastPage: result.lastPage,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: DiscussionHistoryStatus.error,
          errorMessage: discussionErrorMessage(error),
        ),
      );
    }
  }

  Future<void> _onAttendeeRequested(
    HistoryAttendeeRequested event,
    Emitter<DiscussionHistoryState> emit,
  ) async {
    final id = event.attendee.id;
    if (id.isEmpty ||
        state.attendees.containsKey(id) ||
        state.loadingAttendeeIds.contains(id)) {
      return;
    }
    emit(state.copyWith(loadingAttendeeIds: {...state.loadingAttendeeIds, id}));
    try {
      final attendee = await _getAttendee(event.attendee);
      emit(state.copyWith(attendees: {...state.attendees, id: attendee}));
    } catch (_) {
      // The card keeps showing the details that came with the history record.
    } finally {
      emit(
        state.copyWith(
          loadingAttendeeIds: {...state.loadingAttendeeIds}..remove(id),
        ),
      );
    }
  }
}
