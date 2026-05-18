import 'package:equatable/equatable.dart';
import '../../domain/entities/circle_entity.dart';

abstract class CirclesState extends Equatable {
  const CirclesState();

  @override
  List<Object?> get props => [];
}

class CirclesInitial extends CirclesState {}

class CirclesLoading extends CirclesState {}

class CirclesSuccess extends CirclesState {
  final List<CircleEntity> myCircles;
  final List<CircleJoinRequestEntity> joinRequests;
  final List<CircleEntity> allCircles;
  final List<CircleEntity> filteredCircles;
  final String searchQuery;

  const CirclesSuccess({
    required this.myCircles,
    required this.joinRequests,
    required this.allCircles,
    required this.filteredCircles,
    this.searchQuery = '',
  });

  @override
  List<Object?> get props => [myCircles, joinRequests, allCircles, filteredCircles, searchQuery];

  CirclesSuccess copyWith({
    List<CircleEntity>? myCircles,
    List<CircleJoinRequestEntity>? joinRequests,
    List<CircleEntity>? allCircles,
    List<CircleEntity>? filteredCircles,
    String? searchQuery,
  }) {
    return CirclesSuccess(
      myCircles: myCircles ?? this.myCircles,
      joinRequests: joinRequests ?? this.joinRequests,
      allCircles: allCircles ?? this.allCircles,
      filteredCircles: filteredCircles ?? this.filteredCircles,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class CirclesError extends CirclesState {
  final String message;
  const CirclesError(this.message);

  @override
  List<Object?> get props => [message];
}
