import 'package:equatable/equatable.dart';

abstract class SubscriptionEvent extends Equatable {
  const SubscriptionEvent();

  @override
  List<Object?> get props => [];
}

class FetchSubscriptionPlansEvent extends SubscriptionEvent {
  const FetchSubscriptionPlansEvent();
}

class StartCheckoutEvent extends SubscriptionEvent {
  final String planCode;

  const StartCheckoutEvent(this.planCode);

  @override
  List<Object?> get props => [planCode];
}
