import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/event_service.dart';
import '../../data/repositories_impl/circle_repository_impl.dart';
import '../../domain/entities/circle_entity.dart';
import '../../domain/usecases/get_my_circles_usecase.dart';
import '../../domain/usecases/get_my_join_requests_usecase.dart';
import '../../domain/usecases/get_all_circles_usecase.dart';
import '../../data/datasources/circle_remote_data_source.dart';
import 'package:unity/models/notification_payload_models.dart';
import 'circles_event.dart';
import 'circles_state.dart';

class CirclesBloc extends Bloc<CirclesEvent, CirclesState> {
  final GetMyCirclesUseCase getMyCirclesUseCase;
  final GetMyJoinRequestsUseCase getMyJoinRequestsUseCase;
  final GetAllCirclesUseCase getAllCirclesUseCase;
  final CircleRemoteDataSource circleRemoteDataSource;
  final EventService _eventService;

  CirclesBloc({
    required this.getMyCirclesUseCase,
    required this.getMyJoinRequestsUseCase,
    required this.getAllCirclesUseCase,
    required this.circleRemoteDataSource,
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
    if (state is CirclesSuccess && !event.forceRefresh) {
      return;
    }

    if (!event.silent) {
      emit(CirclesLoading());
    }

    try {
      CircleRepositoryImpl.forceRefresh = event.forceRefresh;

      final results = await Future.wait([
        getMyCirclesUseCase(),
        getMyJoinRequestsUseCase(),
        getAllCirclesUseCase(),
        circleRemoteDataSource.getCategories(),
      ]);

      final myCircles = results[0] as List<CircleEntity>;
      final joinRequests = results[1] as List<CircleJoinRequestEntity>;
      final allCircles = results[2] as List<CircleEntity>;
      final categories = results[3] as List<CircleCategoryModel>;

      // Fetch specific events counts for each of My Circles in parallel
      final enrichedMyCircles = await Future.wait(myCircles.map((circle) async {
        try {
          final res = await _eventService.fetchCircleEvents(circle.id);
          if (res['success'] == true && res['data'] != null) {
            final data = res['data'] as Map<String, dynamic>;
            final liveCount = (data['live_events'] as List?)?.length ?? 0;
            final todayCount = (data['today_events'] as List?)?.length ?? 0;
            final upcomingCount = (data['upcoming_events'] as List?)?.length ?? 0;
            return circle.copyWith(
              liveEventsCount: liveCount,
              todayEventsCount: todayCount,
              upcomingEventsCount: upcomingCount,
            );
          }
        } catch (e) {
          // Log or handle error, fallback to 0 count
        }
        return circle;
      }));

      emit(CirclesSuccess(
        myCircles: enrichedMyCircles,
        joinRequests: joinRequests,
        allCircles: allCircles,
        filteredCircles: enrichedMyCircles,
        categories: categories,
      ));
    } catch (e) {
      emit(CirclesError(e.toString()));
    } finally {
      CircleRepositoryImpl.forceRefresh = false;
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
