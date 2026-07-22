import 'package:equatable/equatable.dart';
import 'package:unity/features/impact/data/models/last_month_activity_model.dart';

abstract class LastMonthActivityState extends Equatable {
  const LastMonthActivityState();

  @override
  List<Object?> get props => [];
}

class LastMonthActivityInitial extends LastMonthActivityState {}

class LastMonthActivityLoading extends LastMonthActivityState {}

class LastMonthActivityLoaded extends LastMonthActivityState {
  final LastMonthActivityModel activityModel;

  const LastMonthActivityLoaded(this.activityModel);

  @override
  List<Object?> get props => [activityModel];
}

class LastMonthActivityError extends LastMonthActivityState {
  final String message;

  const LastMonthActivityError(this.message);

  @override
  List<Object?> get props => [message];
}
