import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/models/event_model.dart';
import '../../data/repositories_impl/circle_details_repository_impl.dart';
import '../../domain/entities/circle_details_entity.dart';
import '../../domain/entities/circle_category_status_entity.dart';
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
  final List<ClosedCategoryEntity> closedCategories;
  final List<OpenCategoryNodeEntity> openCategories;

  const CircleDetailsLoaded({
    required this.circle,
    required this.members,
    required this.hasPendingRequest,
    this.pastEvents = const [],
    this.closedCategories = const [],
    this.openCategories = const [],
  });

  @override
  List<Object?> get props => [
        circle,
        members,
        hasPendingRequest,
        pastEvents,
        closedCategories,
        openCategories,
      ];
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
    final cachedClosedCats = CircleDetailsRepositoryImpl.getCachedClosedCategories(event.circleId);
    final cachedOpenCats = CircleDetailsRepositoryImpl.getCachedOpenCategories(event.circleId);

    if (cachedCircle != null) {
      emit(CircleDetailsLoaded(
        circle: cachedCircle,
        members: cachedMembers ?? const [],
        hasPendingRequest: cachedPending ?? false,
        pastEvents: cachedPastEvents ?? const [],
        closedCategories: cachedClosedCats ?? const [],
        openCategories: cachedOpenCats ?? const [],
      ));
    } else {
      emit(CircleDetailsLoading());
    }

    try {
      final circle = await getCircleDetailsUseCase(event.circleId);
      final members = await getCircleMembersUseCase(event.circleId);
      final hasPendingRequest = await checkJoinRequestUseCase(event.circleId);

      List<EventModel> pastEvents = const [];
      try {
        if (getCirclePastEventsUseCase != null) {
          pastEvents = await getCirclePastEventsUseCase!(event.circleId);
        } else {
          pastEvents = await getCircleDetailsUseCase.repository
              .getCirclePastEvents(event.circleId);
        }
      } catch (e) {
        debugPrint('Failed to load past events: $e');
        pastEvents = cachedPastEvents ?? const [];
      }

      List<ClosedCategoryEntity> closedCategories = const [];
      try {
        closedCategories = await getCircleDetailsUseCase.repository
            .getClosedCategories(event.circleId);
      } catch (e) {
        debugPrint('Failed to load closed categories: $e');
        closedCategories = cachedClosedCats ?? const [];
      }

      List<OpenCategoryNodeEntity> openCategories = const [];
      try {
        openCategories = await getCircleDetailsUseCase.repository
            .getOpenCategories(event.circleId);
      } catch (e) {
        debugPrint('Failed to load open categories: $e');
        openCategories = cachedOpenCats ?? const [];
      }

      // Fallback: If either category list is empty, derive from circle.categories
      if (closedCategories.isEmpty && circle.categories.isNotEmpty) {
        final extractedClosed = <ClosedCategoryEntity>[];
        void extractClosed(List<dynamic> cats, [dynamic parent]) {
          for (final cat in cats) {
            final children = cat.children as List<dynamic>? ?? const [];
            if (children.isNotEmpty) {
              extractClosed(children, cat);
            } else if (cat.isClosed == true) {
              extractedClosed.add(
                ClosedCategoryEntity(
                  id: cat.id,
                  name: cat.name,
                  level: cat.level,
                  isClosed: true,
                  parentLevel3: parent != null
                      ? ClosedCategoryParentEntity(id: parent.id, name: parent.name)
                      : null,
                  occupants: cat.occupiedBy is Map<String, dynamic>
                      ? [ClosedCategoryOccupantEntity.fromJson(cat.occupiedBy as Map<String, dynamic>)]
                      : const [],
                ),
              );
            }
          }
        }
        extractClosed(circle.categories);
        if (extractedClosed.isNotEmpty) {
          closedCategories = extractedClosed;
        }
      }

      if (openCategories.isEmpty && circle.categories.isNotEmpty) {
        final extractedOpen = <OpenCategoryNodeEntity>[];
        OpenCategoryNodeEntity? mapToOpen(dynamic cat) {
          final children = cat.children as List<dynamic>? ?? const [];
          if (children.isNotEmpty) {
            final openChildren = children
                .map(mapToOpen)
                .whereType<OpenCategoryNodeEntity>()
                .toList();
            if (openChildren.isNotEmpty) {
              return OpenCategoryNodeEntity(
                id: cat.id,
                name: cat.name,
                level: cat.level,
                isClosed: false,
                children: openChildren,
              );
            }
            return null;
          } else if (cat.isClosed != true) {
            return OpenCategoryNodeEntity(
              id: cat.id,
              name: cat.name,
              level: cat.level,
              isClosed: false,
              children: const [],
            );
          }
          return null;
        }
        for (final cat in circle.categories) {
          final mapped = mapToOpen(cat);
          if (mapped != null) {
            extractedOpen.add(mapped);
          }
        }
        if (extractedOpen.isNotEmpty) {
          openCategories = extractedOpen;
        }
      }

      emit(CircleDetailsLoaded(
        circle: circle,
        members: members,
        hasPendingRequest: hasPendingRequest,
        pastEvents: pastEvents,
        closedCategories: closedCategories,
        openCategories: openCategories,
      ));
    } catch (e) {
      if (state is! CircleDetailsLoaded) {
        emit(CircleDetailsError(e.toString()));
      }
    }
  }
}


