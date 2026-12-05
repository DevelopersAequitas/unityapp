import 'package:equatable/equatable.dart';
import '../../domain/entities/autopay_entities.dart';

abstract class AutoPayEvent extends Equatable {
  const AutoPayEvent();

  @override
  List<Object?> get props => [];
}

/// Loads current subscription, manual renewal eligibility, and AutoPay plans.
class AutoPayLoadRequested extends AutoPayEvent {
  const AutoPayLoadRequested({this.silent = false});
  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Fetches fresh plan terms & quote_hash before opening the consent screen.
class AutoPayPlanTermsRequested extends AutoPayEvent {
  const AutoPayPlanTermsRequested(this.planId);
  final String planId;

  @override
  List<Object?> get props => [planId];
}

/// Fetches fresh plan terms and immediately creates a subscription for direct Razorpay checkout.
class AutoPayDirectCheckoutRequested extends AutoPayEvent {
  const AutoPayDirectCheckoutRequested(this.planId);
  final String planId;

  @override
  List<Object?> get props => [planId];
}

/// Clears transient selected quote / checkout session / messages.
class AutoPayTransientCleared extends AutoPayEvent {
  const AutoPayTransientCleared();
}

/// Peer ticked consent and tapped Authorize AutoPay.
class AutoPayAuthorizeRequested extends AutoPayEvent {
  const AutoPayAuthorizeRequested(this.quote);
  final AutoPayPlanEntity quote;

  @override
  List<Object?> get props => [quote];
}

/// Razorpay Checkout succeeded; verify with backend and poll if needed.
class AutoPayCheckoutSucceeded extends AutoPayEvent {
  const AutoPayCheckoutSucceeded({
    required this.subscriptionId,
    required this.razorpayPaymentId,
    required this.razorpaySubscriptionId,
    required this.razorpaySignature,
  });

  final String subscriptionId;
  final String razorpayPaymentId;
  final String razorpaySubscriptionId;
  final String razorpaySignature;

  @override
  List<Object?> get props => [
        subscriptionId,
        razorpayPaymentId,
        razorpaySubscriptionId,
        razorpaySignature,
      ];
}

/// Razorpay Checkout closed or failed; query server for real state.
class AutoPayCheckoutFailed extends AutoPayEvent {
  const AutoPayCheckoutFailed({
    required this.subscriptionId,
    this.errorCode,
    this.errorMessage,
  });

  final String subscriptionId;
  final int? errorCode;
  final String? errorMessage;

  @override
  List<Object?> get props => [subscriptionId, errorCode, errorMessage];
}

/// Polls/refreshes a specific subscription (e.g. verifying or after resume).
class AutoPaySubscriptionRefreshed extends AutoPayEvent {
  const AutoPaySubscriptionRefreshed(this.subscriptionId);
  final String subscriptionId;

  @override
  List<Object?> get props => [subscriptionId];
}

/// Cancels AutoPay subscription.
class AutoPayCancelRequested extends AutoPayEvent {
  const AutoPayCancelRequested({
    required this.subscriptionId,
    this.reason,
  });

  final String subscriptionId;
  final String? reason;

  @override
  List<Object?> get props => [subscriptionId, reason];
}

/// Requests hosted link to update failed payment method.
class AutoPayPaymentMethodLinkRequested extends AutoPayEvent {
  const AutoPayPaymentMethodLinkRequested(this.subscriptionId);
  final String subscriptionId;

  @override
  List<Object?> get props => [subscriptionId];
}

/// Loads paginated AutoPay payment history.
class AutoPayPaymentsLoadRequested extends AutoPayEvent {
  const AutoPayPaymentsLoadRequested({
    this.page = 1,
    this.loadMore = false,
  });

  final int page;
  final bool loadMore;

  @override
  List<Object?> get props => [page, loadMore];
}
