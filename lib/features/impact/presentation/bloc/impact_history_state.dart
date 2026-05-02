import 'package:equatable/equatable.dart';
import 'package:unity/features/impact/domain/entities/impact_history.dart';

abstract class ImpactHistoryState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ImpactHistoryInitial extends ImpactHistoryState {}
class ImpactHistoryLoading extends ImpactHistoryState {}
class ImpactHistoryLoaded extends ImpactHistoryState {
  final List<ImpactHistory> items;
  ImpactHistoryLoaded(this.items);
  @override
  List<Object?> get props => [items];
}
class ImpactHistoryError extends ImpactHistoryState {
  final String message;
  ImpactHistoryError(this.message);
  @override
  List<Object?> get props => [message];
}
