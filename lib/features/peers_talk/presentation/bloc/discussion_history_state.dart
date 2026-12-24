import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/entities/discussion_history_entity.dart';

enum DiscussionHistoryStatus { initial, loading, success, error }

class DiscussionHistoryState extends Equatable {
  const DiscussionHistoryState({
    this.status = DiscussionHistoryStatus.initial,
    this.records = const [],
    this.page = 1,
    this.lastPage = 1,
    this.errorMessage,
    this.attendees = const {},
    this.loadingAttendeeIds = const {},
  });

  final DiscussionHistoryStatus status;
  final List<DiscussionRecordEntity> records;
  final int page, lastPage;
  final String? errorMessage;

  /// Completed attendee profiles by peer id.
  final Map<String, PeerEntity> attendees;
  final Set<String> loadingAttendeeIds;

  bool get isLoading =>
      status == DiscussionHistoryStatus.initial ||
      status == DiscussionHistoryStatus.loading;

  DiscussionHistoryState copyWith({
    DiscussionHistoryStatus? status,
    List<DiscussionRecordEntity>? records,
    int? page,
    int? lastPage,
    String? errorMessage,
    bool clearError = false,
    Map<String, PeerEntity>? attendees,
    Set<String>? loadingAttendeeIds,
  }) => DiscussionHistoryState(
    status: status ?? this.status,
    records: records ?? this.records,
    page: page ?? this.page,
    lastPage: lastPage ?? this.lastPage,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    attendees: attendees ?? this.attendees,
    loadingAttendeeIds: loadingAttendeeIds ?? this.loadingAttendeeIds,
  );

  @override
  List<Object?> get props => [
    status,
    records,
    page,
    lastPage,
    errorMessage,
    attendees,
    loadingAttendeeIds,
  ];
}
