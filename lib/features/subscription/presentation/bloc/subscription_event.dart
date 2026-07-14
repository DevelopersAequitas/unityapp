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
  final String? phone;

  const StartCheckoutEvent(this.planCode, {this.phone});

  @override
  List<Object?> get props => [planCode, phone];
}

class FetchSubscriptionHistoryEvent extends SubscriptionEvent {
  const FetchSubscriptionHistoryEvent();
}
