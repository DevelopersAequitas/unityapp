import 'package:equatable/equatable.dart';
import '../../domain/entities/meeting.dart';

class MeetingState extends Equatable {
  final List<Meeting> sentMeetings;
  final List<Meeting> pendingMeetings;
  final List<Meeting> historyMeetings;
  final bool isSentLoading;
  final bool isPendingLoading;
  final bool isHistoryLoading;
  final bool hasMoreSent;
  final bool hasMorePending;
  final String? error;
  final String? successMessage;

  const MeetingState({
    this.sentMeetings = const [],
    this.pendingMeetings = const [],
    this.historyMeetings = const [],
    this.isSentLoading = false,
    this.isPendingLoading = false,
    this.isHistoryLoading = false,
    this.hasMoreSent = false,
    this.hasMorePending = false,
    this.error,
    this.successMessage,
  });

  MeetingState copyWith({
    List<Meeting>? sentMeetings,
    List<Meeting>? pendingMeetings,
    List<Meeting>? historyMeetings,
    bool? isSentLoading,
    bool? isPendingLoading,
    bool? isHistoryLoading,
    bool? hasMoreSent,
    bool? hasMorePending,
    String? error,
    String? successMessage,
  }) {
    return MeetingState(
      sentMeetings: sentMeetings ?? this.sentMeetings,
      pendingMeetings: pendingMeetings ?? this.pendingMeetings,
      historyMeetings: historyMeetings ?? this.historyMeetings,
      isSentLoading: isSentLoading ?? this.isSentLoading,
      isPendingLoading: isPendingLoading ?? this.isPendingLoading,
      isHistoryLoading: isHistoryLoading ?? this.isHistoryLoading,
      hasMoreSent: hasMoreSent ?? this.hasMoreSent,
      hasMorePending: hasMorePending ?? this.hasMorePending,
      error: error,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    sentMeetings, pendingMeetings, historyMeetings,
    isSentLoading, isPendingLoading, isHistoryLoading,
    hasMoreSent, hasMorePending, error, successMessage,
  ];
}
