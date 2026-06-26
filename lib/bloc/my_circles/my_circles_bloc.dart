import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_event.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/services/circle_service.dart';

class MyCirclesBloc extends Bloc<MyCirclesEvent, MyCirclesState> {
  final CircleService _circleService;

  MyCirclesBloc({
    required CircleService circleService,
  })  : _circleService = circleService,
        super(MyCirclesInitial()) {
    on<FetchMyCirclesEvent>(_onFetchMyCircles);
    on<LoadMoreCirclesEvent>(_onLoadMoreCircles);
  }

  Future<void> _onFetchMyCircles(
    FetchMyCirclesEvent event,
    Emitter<MyCirclesState> emit,
  ) async {
    // 1. Emit cached circles first for instant UI response if not loaded yet
    if (state is! MyCirclesLoaded) {
      try {
        final cachedCircles = await _circleService.getCachedMyCircles();
        if (cachedCircles.isNotEmpty) {
          emit(MyCirclesLoaded(
            circles: cachedCircles,
            currentPage: 1,
            hasReachedMax: true,
            isFetchingMore: false,
          ));
        }
      } catch (_) {}
    }

    if (state is! MyCirclesLoaded) {
      emit(MyCirclesLoading());
    }

    try {
      final circles = await _circleService.fetchMyCircles();
      emit(MyCirclesLoaded(
        circles: circles,
        currentPage: 1,
        hasReachedMax: true,
        isFetchingMore: false,
      ));
    } catch (e) {
      if (state is! MyCirclesLoaded) {
        emit(MyCirclesError(e.toString()));
      }
    }
  }

  Future<void> _onLoadMoreCircles(
    LoadMoreCirclesEvent event,
    Emitter<MyCirclesState> emit,
  ) async {
    // If we already have backend support for /my-circles?page=N, implement it here.
    // For now, it's a no-op as fetchMyCircles returns all.
  }
}

