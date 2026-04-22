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

  const MyCirclesLoaded(this.circles);

  @override
  List<Object?> get props => [circles];
}

class MyCirclesError extends MyCirclesState {
  final String message;

  const MyCirclesError(this.message);

  @override
  List<Object?> get props => [message];
}
