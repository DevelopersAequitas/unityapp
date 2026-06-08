import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/models/event_model.dart';
import '../../domain/entities/circle_entity.dart';
import '../../domain/usecases/get_my_circles_usecase.dart';
import '../../domain/usecases/get_my_join_requests_usecase.dart';
import '../../domain/usecases/get_all_circles_usecase.dart';
import 'circles_event.dart';
import 'circles_state.dart';

class CirclesBloc extends Bloc<CirclesEvent, CirclesState> {
  final GetMyCirclesUseCase getMyCirclesUseCase;
  final GetMyJoinRequestsUseCase getMyJoinRequestsUseCase;
  final GetAllCirclesUseCase getAllCirclesUseCase;
  final EventService _eventService;

  CirclesBloc({
    required this.getMyCirclesUseCase,
    required this.getMyJoinRequestsUseCase,
    required this.getAllCirclesUseCase,
    EventService? eventService,
  })  : _eventService = eventService ?? EventService(),
        super(CirclesInitial()) {
    on<FetchCirclesDataEvent>(_onFetchCirclesData);
    on<SearchCirclesEvent>(_onSearchCircles);
  }

  Future<void> _onFetchCirclesData(
    FetchCirclesDataEvent event,
    Emitter<CirclesState> emit,
  ) async {
    if (!event.silent) {
      emit(CirclesLoading());
    }

    try {
      final results = await Future.wait([
        getMyCirclesUseCase(),
        getMyJoinRequestsUseCase(),
        getAllCirclesUseCase(),
        _eventService.fetchEvents(page: 1, perPage: 100),
      ]);

      final myCircles = results[0] as List<CircleEntity>;
      final joinRequests = results[1] as List<CircleJoinRequestEntity>;
      final allCircles = results[2] as List<CircleEntity>;
      final eventsResult = results[3] as Map<String, dynamic>;

      final List<EventModel> eventsList = eventsResult['success'] == true && eventsResult['events'] != null
          ? List<EventModel>.from(eventsResult['events'])
          : <EventModel>[];

      final now = DateTime.now();

      List<CircleEntity> enrichCircles(List<CircleEntity> list) {
        return list.map((circle) {
          final circleEvents = eventsList.where((e) => e.circle?.id == circle.id).toList();

          final liveCount = circleEvents.where((e) => e.endAt.isAfter(now) && e.startAt.isBefore(now)).length;
          final todayCount = circleEvents.where((e) {
            final startLocal = e.startAt.toLocal();
            final nowLocal = now.toLocal();
            final isSameDay = startLocal.year == nowLocal.year &&
                startLocal.month == nowLocal.month &&
                startLocal.day == nowLocal.day;
            final isCurrentlyRunning = now.isAfter(e.startAt) && now.isBefore(e.endAt);
            return isSameDay && !isCurrentlyRunning && !e.endAt.isBefore(now);
          }).length;
          final upcomingCount = circleEvents.where((e) {
            final startLocal = e.startAt.toLocal();
            final nowLocal = now.toLocal();
            final todayEnd = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 23, 59, 59, 999);
            return e.startAt.isAfter(todayEnd);
          }).length;

          return circle.copyWith(
            liveEventsCount: liveCount,
            todayEventsCount: todayCount,
            upcomingEventsCount: upcomingCount,
          );
        }).toList();
      }

      final enrichedMyCircles = enrichCircles(myCircles);
      final enrichedAllCircles = enrichCircles(allCircles);

      emit(CirclesSuccess(
        myCircles: enrichedMyCircles,
        joinRequests: joinRequests,
        allCircles: enrichedAllCircles,
        filteredCircles: enrichedMyCircles,
      ));
    } catch (e) {
      emit(CirclesError(e.toString()));
    }
  }

  void _onSearchCircles(
    SearchCirclesEvent event,
    Emitter<CirclesState> emit,
  ) {
    final currentState = state;
    if (currentState is CirclesSuccess) {
      final query = event.query.toLowerCase();
      if (query.isEmpty) {
        emit(currentState.copyWith(
          filteredCircles: currentState.myCircles,
          searchQuery: '',
        ));
      } else {
        final filtered = currentState.myCircles.where((circle) {
          return circle.name.toLowerCase().contains(query) ||
              circle.tagline.toLowerCase().contains(query);
        }).toList();
        emit(currentState.copyWith(
          filteredCircles: filtered,
          searchQuery: event.query,
        ));
      }
    }
  }
}
