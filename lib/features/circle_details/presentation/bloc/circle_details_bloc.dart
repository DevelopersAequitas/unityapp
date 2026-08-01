import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/models/event_model.dart';
import '../../data/repositories_impl/circle_details_repository_impl.dart';
import '../../domain/entities/circle_details_entity.dart';
import '../../domain/usecases/circle_details_usecases.dart';

// Events
abstract class CircleDetailsEvent extends Equatable {
  const CircleDetailsEvent();
  @override
  List<Object?> get props => [];
}

class FetchCircleDetailsEvent extends CircleDetailsEvent {
  final String circleId;
  const FetchCircleDetailsEvent(this.circleId);
  @override
  List<Object?> get props => [circleId];
}

// States
abstract class CircleDetailsState extends Equatable {
  const CircleDetailsState();
  @override
  List<Object?> get props => [];
}

class CircleDetailsInitial extends CircleDetailsState {}

class CircleDetailsLoading extends CircleDetailsState {}

class CircleDetailsLoaded extends CircleDetailsState {
  final CircleDetailsEntity circle;
  final List<CircleMemberEntity> members;
  final bool hasPendingRequest;
  final List<EventModel> pastEvents;

  const CircleDetailsLoaded({
    required this.circle,
    required this.members,
    required this.hasPendingRequest,
    this.pastEvents = const [],
  });

  @override
  List<Object?> get props => [circle, members, hasPendingRequest, pastEvents];
}

class CircleDetailsError extends CircleDetailsState {
  final String message;
  const CircleDetailsError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class CircleDetailsBloc extends Bloc<CircleDetailsEvent, CircleDetailsState> {
  final GetCircleDetailsUseCase getCircleDetailsUseCase;
  final GetCircleMembersUseCase getCircleMembersUseCase;
  final CheckJoinRequestUseCase checkJoinRequestUseCase;
  final GetCirclePastEventsUseCase? getCirclePastEventsUseCase;

  CircleDetailsBloc({
    required this.getCircleDetailsUseCase,
    required this.getCircleMembersUseCase,
    required this.checkJoinRequestUseCase,
    this.getCirclePastEventsUseCase,
  }) : super(CircleDetailsInitial()) {
    on<FetchCircleDetailsEvent>(_onFetchCircleDetails);
  }

  Future<void> _onFetchCircleDetails(
    FetchCircleDetailsEvent event,
    Emitter<CircleDetailsState> emit,
  ) async {
    final cachedCircle = CircleDetailsRepositoryImpl.getCachedDetails(event.circleId);
    final cachedMembers = CircleDetailsRepositoryImpl.getCachedMembers(event.circleId);
    final cachedPending = CircleDetailsRepositoryImpl.getCachedPendingRequest(event.circleId);
    final cachedPastEvents = CircleDetailsRepositoryImpl.getCachedPastEvents(event.circleId);

    if (cachedCircle != null && cachedMembers != null && cachedPending != null && cachedPastEvents != null) {
      emit(CircleDetailsLoaded(
        circle: cachedCircle,
        members: cachedMembers,
        hasPendingRequest: cachedPending,
        pastEvents: cachedPastEvents,
      ));
      return;
    }

    emit(CircleDetailsLoading());
    try {
      final circle = await getCircleDetailsUseCase(event.circleId);
      final members = await getCircleMembersUseCase(event.circleId);
      final hasPendingRequest = await checkJoinRequestUseCase(event.circleId);

      List<EventModel> pastEvents = const [];
      try {
        if (getCirclePastEventsUseCase != null) {
          pastEvents = await getCirclePastEventsUseCase!(event.circleId);
        } else {
          pastEvents = await getCircleDetailsUseCase.repository.getCirclePastEvents(event.circleId);
        }
      } catch (e) {
        debugPrint('Failed to load past events: $e');
        pastEvents = const [];
      }

      emit(CircleDetailsLoaded(
        circle: circle,
        members: members,
        hasPendingRequest: hasPendingRequest,
        pastEvents: pastEvents,
      ));
    } catch (e) {
      emit(CircleDetailsError(e.toString()));
    }
  }
}


