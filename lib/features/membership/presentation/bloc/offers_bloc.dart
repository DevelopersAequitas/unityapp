import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/offers_remote_datasource.dart';
import '../../data/models/offer_models.dart';
import '../../domain/entities/offer_entities.dart';
import 'offers_event.dart';
import 'offers_state.dart';

class OffersBloc extends Bloc<OffersEvent, OffersState> {
  OffersBloc({required this.dataSource}) : super(const OffersState()) {
    on<OffersLoadRequested>(
      _onLoadRequested,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );
    on<OfferPlanSelected>(_onPlanSelected);
    on<OfferClaimRequested>(_onClaimRequested);
    on<OfferAuthorizationVerified>(_onAuthorizationVerified);
    on<OfferAuthorizationFailed>(_onAuthorizationFailed);
    on<OfferChangePlanRequested>(_onChangePlanRequested);
    on<OfferCancelSubscriptionRequested>(_onCancelSubscriptionRequested);
    on<OfferTransientCleared>(_onTransientCleared);
  }

  final OffersRemoteDataSource dataSource;
  String? _claimIdempotencyKey;

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
  }

  Future<bool> refreshEligibility() {
    final result = Completer<bool>();
    add(OffersLoadRequested(silent: true, eligibility: result));
    return result.future;
  }

  Future<void> _onLoadRequested(
    OffersLoadRequested event,
    Emitter<OffersState> emit,
  ) async {
    if (!event.silent) {
      emit(
        state.copyWith(
          status: OffersStatus.loading,
          clearErrorMessage: true,
          clearInfoMessage: true,
          justActivated: false,
        ),
      );
    }

    List<OfferEntity> offers = state.offers;
    var offersLoaded = false;
    // A refresh must not carry a prior account's subscription into this check.
    MySubscriptionEntity? mySub;

    await Future.wait([
      dataSource
          .getOffers()
          .then((v) {
            offers = v;
            offersLoaded = true;
          })
          .catchError((e) {
            if (e is OfferApiException && e.isAutopayDisabled) {
              offers = const [];
            }
            debugPrint('[OffersBloc] getOffers error: $e');
          }),
      dataSource
          .getMySubscription()
          .then((v) {
            mySub = v;
          })
          .catchError((e) {
            debugPrint('[OffersBloc] getMySubscription error: $e');
          })
          .timeout(
            const Duration(seconds: 4),
            onTimeout: () {
              debugPrint('[OffersBloc] getMySubscription timed out');
            },
          ),
    ]);

    final next = state.copyWith(
      status: OffersStatus.ready,
      offers: offers,
      offersConfirmed: offersLoaded,
      mySubscription: mySub,
      clearMySubscription: mySub == null,
    );
    final offer = next.primaryOffer;
    final selection = offer?.findPlan(state.selectedPlanId)?.id;
    final loaded = next.copyWith(
      selectedPlanId: selection,
      clearSelectedPlanId: selection == null,
    );
    emit(loaded);
    event.eligibility?.complete(offersLoaded && loaded.hasClaimableOffer);
  }

  void _onPlanSelected(OfferPlanSelected event, Emitter<OffersState> emit) {
    emit(state.copyWith(selectedPlanId: event.planId, clearErrorMessage: true));
  }

  Future<void> _onClaimRequested(
    OfferClaimRequested event,
    Emitter<OffersState> emit,
  ) async {
    _claimIdempotencyKey ??= _generateUuidV4();
    emit(
      state.copyWith(
        status: OffersStatus.busy,
        clearClaimSession: true,
        clearErrorMessage: true,
        clearInfoMessage: true,
        justActivated: false,
      ),
    );

    try {
      final session = await dataSource.claimOffer(
        offerId: event.offerId,
        selectedPlanId: event.selectedPlanId,
        idempotencyKey: _claimIdempotencyKey!,
      );
      emit(state.copyWith(status: OffersStatus.ready, claimSession: session));
    } on OfferApiException catch (e) {
      _claimIdempotencyKey = null;
      emit(state.copyWith(status: OffersStatus.error, errorMessage: e.message));
    } catch (_) {
      // Keep _claimIdempotencyKey on network failure so retry is idempotent.
      emit(
        state.copyWith(
          status: OffersStatus.error,
          errorMessage: 'Network error. Please tap Claim Offer again.',
        ),
      );
    }
  }

  Future<void> _onAuthorizationVerified(
    OfferAuthorizationVerified event,
    Emitter<OffersState> emit,
  ) async {
    emit(
      state.copyWith(
        status: OffersStatus.busy,
        isConfirmingPayment: true,
        clearClaimSession: true,
        clearErrorMessage: true,
      ),
    );

    try {
      final verifyData = await dataSource.verifyAuthorization(
        subscriptionId: event.subscriptionId,
        razorpayPaymentId: event.razorpayPaymentId,
        razorpaySubscriptionId: event.razorpaySubscriptionId,
        razorpaySignature: event.razorpaySignature,
      );

      _claimIdempotencyKey = null;

      bool isFinal =
          verifyData['is_final'] != false &&
          verifyData['display_status'] != 'verifying';

      MySubscriptionEntity? latestSub;
      if (!isFinal) {
        // Poll GET /my-subscription every 3 seconds up to 5 attempts.
        for (var i = 0; i < 5; i++) {
          await Future.delayed(const Duration(seconds: 3));
          try {
            latestSub = await dataSource.getMySubscription();
            if (!latestSub.isVerifying) {
              isFinal = true;
              break;
            }
          } catch (_) {}
        }
      }

      latestSub ??= await dataSource.getMySubscription().catchError(
        (_) => const MySubscriptionEntity(),
      );
      final updatedOffers = await dataSource.getOffers().catchError(
        (_) => state.offers,
      );

      emit(
        state.copyWith(
          status: OffersStatus.ready,
          isConfirmingPayment: false,
          mySubscription: latestSub,
          offers: updatedOffers,
          justActivated: true,
          infoMessage: isFinal
              ? 'Offer activated! Your membership is now active.'
              : 'Confirming your payment...',
        ),
      );
    } on OfferApiException catch (e) {
      emit(
        state.copyWith(
          status: OffersStatus.error,
          isConfirmingPayment: false,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: OffersStatus.error,
          isConfirmingPayment: false,
          errorMessage:
              'We are confirming your payment. Please refresh in a moment.',
        ),
      );
    }
  }

  Future<void> _onAuthorizationFailed(
    OfferAuthorizationFailed event,
    Emitter<OffersState> emit,
  ) async {
    _claimIdempotencyKey = null;
    MySubscriptionEntity? latestSub = state.mySubscription;
    try {
      latestSub = await dataSource.getMySubscription();
    } catch (_) {}

    emit(
      state.copyWith(
        status: OffersStatus.ready,
        isConfirmingPayment: false,
        clearClaimSession: true,
        mySubscription: latestSub,
        errorMessage:
            event.message ?? 'Payment was not completed. Please try again.',
      ),
    );
  }

  Future<void> _onChangePlanRequested(
    OfferChangePlanRequested event,
    Emitter<OffersState> emit,
  ) async {
    emit(
      state.copyWith(
        status: OffersStatus.busy,
        clearClaimSession: true,
        clearErrorMessage: true,
        clearInfoMessage: true,
      ),
    );

    try {
      final res = await dataSource.changeRecurringPlan(
        subscriptionId: event.subscriptionId,
        selectedPlanId: event.selectedPlanId,
      );

      if (res['payment_initialization'] is Map) {
        final session = OfferClaimSessionModel.fromJson(res);
        emit(
          state.copyWith(
            status: OffersStatus.ready,
            claimSession: session,
            selectedPlanId: event.selectedPlanId,
          ),
        );
        return;
      }

      final latestSub = await dataSource.getMySubscription().catchError(
        (_) => state.mySubscription ?? const MySubscriptionEntity(),
      );
      emit(
        state.copyWith(
          status: OffersStatus.ready,
          mySubscription: latestSub,
          selectedPlanId: event.selectedPlanId,
          infoMessage: 'Recurring plan updated for your next billing cycle.',
        ),
      );
    } on OfferApiException catch (e) {
      emit(
        state.copyWith(
          status: OffersStatus.error,
          errorMessage: e.isMandateReauthRequired
              ? 'UPI/eMandate plans cannot be changed mid-mandate. Please cancel at cycle end and re-subscribe with your new plan.'
              : e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: OffersStatus.error,
          errorMessage: 'Failed to change recurring plan. Please try again.',
        ),
      );
    }
  }

  Future<void> _onCancelSubscriptionRequested(
    OfferCancelSubscriptionRequested event,
    Emitter<OffersState> emit,
  ) async {
    emit(
      state.copyWith(
        status: OffersStatus.busy,
        clearErrorMessage: true,
        clearInfoMessage: true,
      ),
    );
    try {
      await dataSource.cancelSubscription(
        event.subscriptionId,
        reason: event.reason ?? 'User requested cancellation',
      );
      final latestSub = await dataSource.getMySubscription().catchError(
        (_) => state.mySubscription ?? const MySubscriptionEntity(),
      );
      final updatedOffers = await dataSource.getOffers().catchError(
        (_) => state.offers,
      );
      emit(
        state.copyWith(
          status: OffersStatus.ready,
          mySubscription: latestSub,
          offers: updatedOffers,
          justActivated: true,
          infoMessage:
              'AutoPay cancelled. Access remains active until expiry date.',
        ),
      );
    } on OfferApiException catch (e) {
      emit(state.copyWith(status: OffersStatus.error, errorMessage: e.message));
    } catch (_) {
      emit(
        state.copyWith(
          status: OffersStatus.error,
          errorMessage: 'Failed to cancel subscription. Please try again.',
        ),
      );
    }
  }

  void _onTransientCleared(
    OfferTransientCleared event,
    Emitter<OffersState> emit,
  ) {
    emit(
      state.copyWith(
        clearClaimSession: true,
        clearErrorMessage: true,
        clearInfoMessage: true,
        justActivated: false,
      ),
    );
  }
}
