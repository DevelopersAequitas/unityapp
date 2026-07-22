import 'package:equatable/equatable.dart';

abstract class LastMonthActivityEvent extends Equatable {
  const LastMonthActivityEvent();

  @override
  List<Object?> get props => [];
}

class FetchLastMonthActivity extends LastMonthActivityEvent {}
