import 'package:equatable/equatable.dart';

abstract class ImpactHistoryEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class FetchImpactHistory extends ImpactHistoryEvent {}
