import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';
import '../../domain/usecases/get_circle_members_usecase.dart';

// Events
abstract class CircleMembersEvent extends Equatable {
  const CircleMembersEvent();
  @override
  List<Object?> get props => [];
}

class FetchCircleMembersEvent extends CircleMembersEvent {
  final String circleId;
  const FetchCircleMembersEvent(this.circleId);
  @override
  List<Object?> get props => [circleId];
}

class SearchCircleMembersEvent extends CircleMembersEvent {
  final String query;
  const SearchCircleMembersEvent(this.query);
  @override
  List<Object?> get props => [query];
}

// State
abstract class CircleMembersState extends Equatable {
  const CircleMembersState();
  @override
  List<Object?> get props => [];
}

class CircleMembersInitial extends CircleMembersState {}

class CircleMembersLoading extends CircleMembersState {}

class CircleMembersLoaded extends CircleMembersState {
  final List<CircleMemberEntity> allMembers;
  final List<CircleMemberEntity> filteredMembers;
  final String searchQuery;

  const CircleMembersLoaded({
    required this.allMembers,
    required this.filteredMembers,
    this.searchQuery = '',
  });

  @override
  List<Object?> get props => [allMembers, filteredMembers, searchQuery];

  CircleMembersLoaded copyWith({
    List<CircleMemberEntity>? allMembers,
    List<CircleMemberEntity>? filteredMembers,
    String? searchQuery,
  }) {
    return CircleMembersLoaded(
      allMembers: allMembers ?? this.allMembers,
      filteredMembers: filteredMembers ?? this.filteredMembers,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class CircleMembersError extends CircleMembersState {
  final String message;
  const CircleMembersError(this.message);
  @override
  List<Object?> get props => [message];
}

// Bloc
class CircleMembersBloc extends Bloc<CircleMembersEvent, CircleMembersState> {
  final GetCircleMembersUseCase getCircleMembersUseCase;

  CircleMembersBloc({required this.getCircleMembersUseCase})
      : super(CircleMembersInitial()) {
    on<FetchCircleMembersEvent>(_onFetchMembers);
    on<SearchCircleMembersEvent>(_onSearchMembers);
  }

  Future<void> _onFetchMembers(
      FetchCircleMembersEvent event, Emitter<CircleMembersState> emit) async {
    emit(CircleMembersLoading());
    try {
      final members = await getCircleMembersUseCase(event.circleId);
      emit(CircleMembersLoaded(allMembers: members, filteredMembers: members));
    } catch (e) {
      emit(CircleMembersError(e.toString()));
    }
  }

  void _onSearchMembers(
      SearchCircleMembersEvent event, Emitter<CircleMembersState> emit) {
    if (state is CircleMembersLoaded) {
      final currentState = state as CircleMembersLoaded;
      final query = event.query.toLowerCase();
      
      if (query.isEmpty) {
        emit(currentState.copyWith(
          filteredMembers: currentState.allMembers,
          searchQuery: '',
        ));
      } else {
        final filtered = currentState.allMembers.where((m) {
          return m.name.toLowerCase().contains(query) ||
                 m.username.toLowerCase().contains(query);
        }).toList();
        
        emit(currentState.copyWith(
          filteredMembers: filtered,
          searchQuery: event.query,
        ));
      }
    }
  }
}
