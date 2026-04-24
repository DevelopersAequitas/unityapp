import 'package:equatable/equatable.dart';
import 'package:unity/models/circle_model.dart';

abstract class MyCirclesState extends Equatable {
  const MyCirclesState();

  @override
  List<Object?> get props => [];
}

class MyCirclesInitial extends MyCirclesState {}

class MyCirclesLoading extends MyCirclesState {}

class MyCirclesLoaded extends MyCirclesState {
  final List<CircleModel> circles;
  final int currentPage;
  final bool hasReachedMax;
  final bool isFetchingMore;

  const MyCirclesLoaded({
    required this.circles,
    this.currentPage = 1,
    this.hasReachedMax = false,
    this.isFetchingMore = false,
  });

  MyCirclesLoaded copyWith({
    List<CircleModel>? circles,
    int? currentPage,
    bool? hasReachedMax,
    bool? isFetchingMore,
  }) {
    return MyCirclesLoaded(
      circles: circles ?? this.circles,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
    );
  }

  @override
  List<Object?> get props => [circles, currentPage, hasReachedMax, isFetchingMore];
}


class MyCirclesError extends MyCirclesState {
  final String message;

  const MyCirclesError(this.message);

  @override
  List<Object?> get props => [message];
}
