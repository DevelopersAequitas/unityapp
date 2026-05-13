import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_my_circles_usecase.dart';
import '../../domain/usecases/get_my_join_requests_usecase.dart';
import '../../domain/usecases/get_all_circles_usecase.dart';
import 'circles_event.dart';
import 'circles_state.dart';

class CirclesBloc extends Bloc<CirclesEvent, CirclesState> {
  final GetMyCirclesUseCase getMyCirclesUseCase;
  final GetMyJoinRequestsUseCase getMyJoinRequestsUseCase;
  final GetAllCirclesUseCase getAllCirclesUseCase;

  CirclesBloc({
    required this.getMyCirclesUseCase,
    required this.getMyJoinRequestsUseCase,
    required this.getAllCirclesUseCase,
  }) : super(CirclesInitial()) {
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
      ]);

      final myCircles = results[0] as List;
      final joinRequests = results[1] as List;
      final allCircles = results[2] as List;

      emit(CirclesSuccess(
        myCircles: myCircles.cast(),
        joinRequests: joinRequests.cast(),
        allCircles: allCircles.cast(),
        filteredCircles: myCircles.cast(),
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
