import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class OffersEvent extends Equatable {
  const OffersEvent();

  @override
  List<Object?> get props => [];
}

class OffersLoadRequested extends OffersEvent {
  const OffersLoadRequested({this.silent = false, this.eligibility});
  final bool silent;
  final Completer<bool>? eligibility;

  @override
  List<Object?> get props => [silent, eligibility];
}

class OfferPlanSelected extends OffersEvent {
  const OfferPlanSelected(this.planId);
  final String planId;

  @override
  List<Object?> get props => [planId];
}

class OfferClaimRequested extends OffersEvent {
  const OfferClaimRequested({
    required this.offerId,
    required this.selectedPlanId,
  });

  final String offerId;
  final String selectedPlanId;

  @override
  List<Object?> get props => [offerId, selectedPlanId];
}

class OfferAuthorizationVerified extends OffersEvent {
  const OfferAuthorizationVerified({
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

class OfferAuthorizationFailed extends OffersEvent {
  const OfferAuthorizationFailed({this.message});
  final String? message;

  @override
  List<Object?> get props => [message];
}

class OfferChangePlanRequested extends OffersEvent {
  const OfferChangePlanRequested({
    required this.subscriptionId,
    required this.selectedPlanId,
  });

  final String subscriptionId;
  final String selectedPlanId;

  @override
  List<Object?> get props => [subscriptionId, selectedPlanId];
}

class OfferCancelSubscriptionRequested extends OffersEvent {
  const OfferCancelSubscriptionRequested({
    required this.subscriptionId,
    this.reason,
  });

  final String subscriptionId;
  final String? reason;

  @override
  List<Object?> get props => [subscriptionId, reason];
}

class OfferTransientCleared extends OffersEvent {
  const OfferTransientCleared();
}
