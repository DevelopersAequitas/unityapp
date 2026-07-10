import 'package:equatable/equatable.dart';

abstract class CirclesEvent extends Equatable {
  const CirclesEvent();

  @override
  List<Object?> get props => [];
}

class FetchCirclesDataEvent extends CirclesEvent {
  final bool silent;
  final bool forceRefresh;
  const FetchCirclesDataEvent({this.silent = false, this.forceRefresh = false});

  @override
  List<Object?> get props => [silent, forceRefresh];
}

class SearchCirclesEvent extends CirclesEvent {
  final String query;
  const SearchCirclesEvent(this.query);

  @override
  List<Object?> get props => [query];
}
