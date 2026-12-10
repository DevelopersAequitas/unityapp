import 'package:equatable/equatable.dart';
import '../../domain/entities/offer_entities.dart';

enum OffersStatus { initial, loading, ready, busy, error }

class OffersState extends Equatable {
  const OffersState({
    this.status = OffersStatus.initial,
    this.offers = const [],
    this.offersConfirmed = false,
    this.selectedPlanId,
    this.mySubscription,
    this.claimSession,
    this.isConfirmingPayment = false,
    this.justActivated = false,
    this.errorMessage,
    this.infoMessage,
  });

  final OffersStatus status;
  final List<OfferEntity> offers;
  final bool offersConfirmed;
  final String? selectedPlanId;
  final MySubscriptionEntity? mySubscription;
  final OfferClaimSessionEntity? claimSession;
  final bool isConfirmingPayment;
  final bool justActivated;
  final String? errorMessage;
  final String? infoMessage;

  OfferEntity? get primaryOffer =>
      offers
          .where((offer) => offer.isEligible && offer.eligiblePlans.isNotEmpty)
          .firstOrNull ??
      offers.firstOrNull;

  bool get hasClaimableOffer {
    final offer = primaryOffer;
    return offer != null &&
        offer.isEligible &&
        offer.eligiblePlans.isNotEmpty &&
        mySubscription?.hasLiveSubscription != true;
  }

  OfferEligiblePlanEntity? get selectedPlan =>
      primaryOffer?.findPlan(selectedPlanId);

  OffersState copyWith({
    OffersStatus? status,
    List<OfferEntity>? offers,
    bool? offersConfirmed,
    String? selectedPlanId,
    bool clearSelectedPlanId = false,
    MySubscriptionEntity? mySubscription,
    bool clearMySubscription = false,
    OfferClaimSessionEntity? claimSession,
    bool clearClaimSession = false,
    bool? isConfirmingPayment,
    bool? justActivated,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? infoMessage,
    bool clearInfoMessage = false,
  }) {
    return OffersState(
      status: status ?? this.status,
      offers: offers ?? this.offers,
      offersConfirmed: offersConfirmed ?? this.offersConfirmed,
      selectedPlanId: clearSelectedPlanId
          ? null
          : (selectedPlanId ?? this.selectedPlanId),
      mySubscription: clearMySubscription
          ? null
          : (mySubscription ?? this.mySubscription),
      claimSession: clearClaimSession
          ? null
          : (claimSession ?? this.claimSession),
      isConfirmingPayment: isConfirmingPayment ?? this.isConfirmingPayment,
      justActivated: justActivated ?? this.justActivated,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfoMessage ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    offers,
    offersConfirmed,
    selectedPlanId,
    mySubscription,
    claimSession,
    isConfirmingPayment,
    justActivated,
    errorMessage,
    infoMessage,
  ];
}
