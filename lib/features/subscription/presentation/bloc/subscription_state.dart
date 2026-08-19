import 'package:equatable/equatable.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';

abstract class SubscriptionState extends Equatable {
  const SubscriptionState();

  @override
  List<Object?> get props => [];
}

class SubscriptionInitial extends SubscriptionState {
  const SubscriptionInitial();
}

class SubscriptionLoading extends SubscriptionState {
  const SubscriptionLoading();
}

class SubscriptionPlansLoaded extends SubscriptionState {
  final List<SubscriptionPlan> plans;
  final List<SubscriptionHistory>? history;

  const SubscriptionPlansLoaded(this.plans, {this.history});

  @override
  List<Object?> get props => [plans, history];
}

class SubscriptionError extends SubscriptionState {
  final String message;

  const SubscriptionError(this.message);

  @override
  List<Object?> get props => [message];
}

class SubscriptionCheckoutLoading extends SubscriptionState {
  final List<SubscriptionPlan> plans;

  const SubscriptionCheckoutLoading(this.plans);

  @override
  List<Object?> get props => [plans];
}

class SubscriptionCheckoutSuccess extends SubscriptionState {
  final String checkoutUrl;
  final List<SubscriptionPlan> plans;

  const SubscriptionCheckoutSuccess({required this.checkoutUrl, required this.plans});

  @override
  List<Object?> get props => [checkoutUrl, plans];
}

class SubscriptionCheckoutError extends SubscriptionState {
  final String message;
  final List<SubscriptionPlan> plans;

  const SubscriptionCheckoutError({required this.message, required this.plans});

  @override
  List<Object?> get props => [message, plans];
}

class PaymentOrderCreatedState extends SubscriptionState {
  final Map<String, dynamic> orderData;
  final List<SubscriptionPlan> plans;

  const PaymentOrderCreatedState({required this.orderData, required this.plans});

  @override
  List<Object?> get props => [orderData, plans];
}

class PaymentVerifyingState extends SubscriptionState {
  final List<SubscriptionPlan> plans;

  const PaymentVerifyingState(this.plans);

  @override
  List<Object?> get props => [plans];
}

class PaymentSuccessState extends SubscriptionState {
  final Map<String, dynamic> responseData;
  final List<SubscriptionPlan> plans;

  const PaymentSuccessState({required this.responseData, required this.plans});

  @override
  List<Object?> get props => [responseData, plans];
}

class PaymentFailureState extends SubscriptionState {
  final String message;
  final List<SubscriptionPlan> plans;

  const PaymentFailureState({required this.message, required this.plans});

  @override
  List<Object?> get props => [message, plans];
}
