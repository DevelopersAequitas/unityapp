import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../p2p_meetings/domain/entities/p2p_meeting_entity.dart';
import '../../../p2p_meetings/domain/entities/p2p_meeting_request_entity.dart';
import '../../../p2p_meetings/domain/usecases/get_p2p_meeting_requests_inbox_usecase.dart';
import '../../../p2p_meetings/domain/usecases/get_p2p_meeting_requests_sent_usecase.dart';
import '../../../p2p_meetings/domain/usecases/get_p2p_meetings_history_usecase.dart';
import '../../../planner_calendar/domain/entities/planner_calendar_event_entity.dart';

/// A meeting that already happened, as one line on Today.
class PlannerMeet extends Equatable {
  final String id;
  final String name;
  final String detail;
  final DateTime? when;

  const PlannerMeet({
    required this.id,
    required this.name,
    required this.detail,
    this.when,
  });

  @override
  List<Object?> get props => [id, name, detail, when];
}

class PlannerMeetingsState extends Equatable {
  final bool isLoaded;
  final List<PlannerMeet> recent;

  /// Meetings that are booked, as calendar events.
  final List<PlannerCalendarEventEntity> scheduled;

  const PlannerMeetingsState({
    this.isLoaded = false,
    this.recent = const [],
    this.scheduled = const [],
  });

  @override
  List<Object?> get props => [isLoaded, recent, scheduled];
}

/// The member's one-to-one meetings from the P2P flow: the ones just held,
/// for Today, and the ones booked, for the calendar.
class PlannerMeetingsCubit extends Cubit<PlannerMeetingsState> {
  final GetP2pMeetingRequestsInboxUseCase _inbox;
  final GetP2pMeetingRequestsSentUseCase _sent;
  final GetP2pMeetingsHistoryUseCase _history;

  PlannerMeetingsCubit({
    required GetP2pMeetingRequestsInboxUseCase inbox,
    required GetP2pMeetingRequestsSentUseCase sent,
    required GetP2pMeetingsHistoryUseCase history,
  }) : _inbox = inbox,
       _sent = sent,
       _history = history,
       super(const PlannerMeetingsState());

  Future<List<T>> _safe<T>(Future<List<T>> Function() call) async {
    try {
      return await call();
    } catch (_) {
      return const [];
    }
  }

  Future<void> load() async {
    final (inbox, sent, given, received) = await (
      _safe(() => _inbox()),
      _safe(() => _sent()),
      _safe(() => _history(filter: 'given')),
      _safe(() => _history(filter: 'received')),
    ).wait;
    if (isClosed) return;
    emit(
      PlannerMeetingsState(
        isLoaded: true,
        recent: _recent([...given, ...received]),
        scheduled: [
          for (final r in inbox) ?_event(r, r.requesterName),
          for (final r in sent) ?_event(r, r.inviteeName),
        ],
      ),
    );
  }

  /// Booked meetings that start between [from] and [to].
  Future<List<PlannerCalendarEventEntity>> eventsBetween(
    DateTime from,
    DateTime to,
  ) async {
    if (!state.isLoaded) await load();
    return [
      for (final e in state.scheduled)
        if (!e.start.isBefore(from) && e.start.isBefore(to)) e,
    ];
  }

  static List<PlannerMeet> _recent(List<P2pMeetingEntity> all) {
    final meets = [
      for (final m in all)
        PlannerMeet(
          id: m.id,
          name: m.peerName,
          detail: [
            m.peerCompany,
            m.peerDesignation,
          ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', '),
          when: DateTime.tryParse(m.meetingDate ?? '')?.toLocal(),
        ),
    ]..sort((a, b) => (b.when ?? DateTime(0)).compareTo(a.when ?? DateTime(0)));
    return meets.take(5).toList();
  }

  /// A booked or waiting request with a date becomes a calendar event.
  static PlannerCalendarEventEntity? _event(
    P2pMeetingRequestEntity r,
    String name,
  ) {
    final status = r.status.toLowerCase();
    final start = DateTime.tryParse(r.scheduledAt ?? '')?.toLocal();
    if (start == null || (status != 'accepted' && status != 'pending')) {
      return null;
    }
    return PlannerCalendarEventEntity(
      id: 'p2p-${r.id}',
      source: PlannerEventSource.meeting,
      title: status == 'pending'
          ? 'Meeting with $name (waiting)'
          : 'Meeting with $name',
      start: start,
      end: start.add(const Duration(hours: 1)),
      location: r.place,
    );
  }
}
