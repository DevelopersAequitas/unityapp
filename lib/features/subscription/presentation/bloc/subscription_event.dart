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

class CreatePaymentOrderEvent extends SubscriptionEvent {
  final String membershipPlanId;

  const CreatePaymentOrderEvent(this.membershipPlanId);

  @override
  List<Object?> get props => [membershipPlanId];
}

class VerifyPaymentEvent extends SubscriptionEvent {
  final String razorpayOrderId;
  final String razorpayPaymentId;
  final String razorpaySignature;

  const VerifyPaymentEvent({
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.razorpaySignature,
  });

  @override
  List<Object?> get props => [razorpayOrderId, razorpayPaymentId, razorpaySignature];
}

class FetchSubscriptionHistoryEvent extends SubscriptionEvent {
  const FetchSubscriptionHistoryEvent();
}
