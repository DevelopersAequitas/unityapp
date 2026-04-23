import 'package:equatable/equatable.dart';

abstract class MyCirclesEvent extends Equatable {
  const MyCirclesEvent();

  @override
  List<Object?> get props => [];
}

class FetchMyCirclesEvent extends MyCirclesEvent {}

class LoadMoreCirclesEvent extends MyCirclesEvent {}

