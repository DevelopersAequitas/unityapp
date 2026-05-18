import 'package:equatable/equatable.dart';

abstract class CirclesEvent extends Equatable {
  const CirclesEvent();

  @override
  List<Object?> get props => [];
}

class FetchCirclesDataEvent extends CirclesEvent {
  final bool silent;
  const FetchCirclesDataEvent({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

class SearchCirclesEvent extends CirclesEvent {
  final String query;
  const SearchCirclesEvent(this.query);

  @override
  List<Object?> get props => [query];
}
