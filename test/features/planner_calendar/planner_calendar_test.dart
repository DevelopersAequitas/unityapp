import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_calendar/data/models/planner_calendar_event_model.dart';
import 'package:unity_app/features/planner_calendar/domain/entities/planner_calendar_connection_entity.dart';
import 'package:unity_app/features/planner_calendar/domain/entities/planner_calendar_event_entity.dart';
import 'package:unity_app/features/planner_calendar/domain/repositories/planner_calendar_repository.dart';
import 'package:unity_app/features/planner_calendar/domain/usecases/get_calendar_connection_usecase.dart';
import 'package:unity_app/features/planner_calendar/domain/usecases/get_planner_calendar_events_usecase.dart';
import 'package:unity_app/features/planner_calendar/presentation/bloc/planner_calendar_bloc.dart';
import 'package:unity_app/features/planner_calendar/presentation/bloc/planner_calendar_event.dart';
import 'package:unity_app/features/planner_calendar/domain/usecases/connect_calendar_on_first_open_usecase.dart';
import 'package:unity_app/features/planner_calendar/presentation/bloc/planner_calendar_state.dart';

/// Test double: returns the events it was given and records requested ranges.
class FakeCalendarRepository implements PlannerCalendarRepository {
  List<PlannerCalendarEventEntity> events = [];
  PlannerCalendarConnectionEntity connection =
      const PlannerCalendarConnectionEntity();
  final List<DateTime> requestedFrom = [];
  Object? failWith;

  @override
  Future<List<PlannerCalendarEventEntity>> getEvents(
    DateTime from,
    DateTime to,
  ) async {
    if (failWith != null) throw failWith!;
    requestedFrom.add(from);
    return events;
  }

  @override
  Future<PlannerCalendarConnectionEntity> getConnection() async => connection;

  bool firstAsk = true;
  int connectCalls = 0;

  @override
  Future<bool> claimFirstAsk() async {
    final first = firstAsk;
    firstAsk = false;
    return first;
  }

  @override
  Future<PlannerCalendarConnectionEntity> connect() async {
    connectCalls++;
    return connection;
  }

  @override
  Future<PlannerCalendarConnectionEntity> setCalendarSelected(
    String id,
    bool selected,
  ) async => connection;

  @override
  Future<PlannerCalendarConnectionEntity> disconnect() async => connection;

  @override
  Future<void> openSystemSettings() async {}
}

PlannerCalendarEventEntity _event(
  DateTime start,
  DateTime end, {
  bool allDay = false,
}) => PlannerCalendarEventEntity(
  id: 'e',
  source: PlannerEventSource.device,
  title: 'Event',
  start: start,
  end: end,
  isAllDay: allDay,
);

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('PlannerCalendarEventEntity.occursOn', () {
    test('timed event only touches its own day', () {
      final e = _event(DateTime(2026, 12, 10, 9), DateTime(2026, 12, 10, 10));
      expect(e.occursOn(DateTime(2026, 12, 10)), isTrue);
      expect(e.occursOn(DateTime(2026, 12, 11)), isFalse);
    });

    test('event ending exactly at midnight does not spill into next day', () {
      final e = _event(DateTime(2026, 12, 10, 22), DateTime(2026, 12, 11));
      expect(e.occursOn(DateTime(2026, 12, 10)), isTrue);
      expect(e.occursOn(DateTime(2026, 12, 11)), isFalse);
    });

    test('multi-day all-day event covers every day inclusive', () {
      final e = _event(
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 12),
        allDay: true,
      );
      expect(e.occursOn(DateTime(2026, 12, 10)), isTrue);
      expect(e.occursOn(DateTime(2026, 12, 12)), isTrue);
      expect(e.occursOn(DateTime(2026, 12, 13)), isFalse);
    });
  });

  group('PlannerCalendarEventModel', () {
    test('parses an all-day Peers task using plain dates', () {
      final m = PlannerCalendarEventModel.fromJson({
        'id': 't1',
        'title': 'File report',
        'is_all_day': true,
        'start_date': '2026-12-10',
        'end_date': '2026-12-10',
      })!;
      expect(m.isAllDay, isTrue);
      expect(m.start, DateTime(2026, 12, 10));
      expect(m.source, PlannerEventSource.peersTask);
    });

    test('skips an item with no start', () {
      expect(PlannerCalendarEventModel.fromJson({'id': 'x'}), isNull);
    });
  });

  group('PlannerCalendarBloc', () {
    PlannerCalendarBloc build(FakeCalendarRepository repo) =>
        PlannerCalendarBloc(
          getEvents: GetPlannerCalendarEventsUseCase(repo),
          getConnection: GetCalendarConnectionUseCase(repo),
          connectOnFirstOpen: ConnectCalendarOnFirstOpenUseCase(repo),
        );

    test('loads events for the visible month', () async {
      final repo = FakeCalendarRepository()
        ..events = [
          _event(DateTime.now(), DateTime.now().add(const Duration(hours: 1))),
        ];
      final bloc = build(repo)..add(const PlannerCalendarRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerCalendarStatus.success);
      expect(bloc.state.events, hasLength(1));
      await bloc.close();
    });

    test('shifting the month fetches the new month', () async {
      final repo = FakeCalendarRepository();
      final bloc = build(repo)..add(const PlannerCalendarMonthShifted(1));
      await _settle();
      await _settle();
      final now = DateTime.now();
      expect(repo.requestedFrom.single, DateTime(now.year, now.month + 1));
      await bloc.close();
    });

    test('a failed load becomes a failure state', () async {
      final repo = FakeCalendarRepository()..failWith = Exception('down');
      final bloc = build(repo)..add(const PlannerCalendarRequested());
      await _settle();
      await _settle();
      expect(bloc.state.status, PlannerCalendarStatus.failure);
      await bloc.close();
    });

    test(
      'the first time the tab opens, the phone calendar is offered',
      () async {
        final repo = FakeCalendarRepository();
        final bloc = build(repo)..add(const PlannerCalendarFirstOpened());
        await _settle();
        await _settle();
        expect(repo.connectCalls, 1);
        // It reloads so the phone's events can appear.
        expect(repo.requestedFrom, isNotEmpty);
        await bloc.close();
      },
    );

    test('it is offered only once', () async {
      final repo = FakeCalendarRepository();
      final bloc = build(repo)
        ..add(const PlannerCalendarFirstOpened())
        ..add(const PlannerCalendarFirstOpened());
      await _settle();
      await _settle();
      expect(repo.connectCalls, 1);
      await bloc.close();
    });

    test('a member who was already asked is not asked again', () async {
      final repo = FakeCalendarRepository()..firstAsk = false;
      final bloc = build(repo)..add(const PlannerCalendarFirstOpened());
      await _settle();
      expect(repo.connectCalls, 0);
      expect(repo.requestedFrom, isEmpty);
      await bloc.close();
    });
  });
}
