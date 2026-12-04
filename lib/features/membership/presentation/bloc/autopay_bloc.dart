import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/datasources/autopay_remote_datasource.dart';
import '../../data/models/autopay_models.dart';
import '../../domain/entities/autopay_entities.dart';
import 'autopay_event.dart';
import 'autopay_state.dart';

class AutoPayBloc extends Bloc<AutoPayEvent, AutoPayState> {
  AutoPayBloc({required this.dataSource}) : super(const AutoPayState()) {
    on<AutoPayLoadRequested>(_onLoadRequested);
    on<AutoPayPlanTermsRequested>(_onPlanTermsRequested);
    on<AutoPayDirectCheckoutRequested>(_onDirectCheckoutRequested);
    on<AutoPayTransientCleared>(_onTransientCleared);
    on<AutoPayAuthorizeRequested>(_onAuthorizeRequested);
    on<AutoPayCheckoutSucceeded>(_onCheckoutSucceeded);
    on<AutoPayCheckoutFailed>(_onCheckoutFailed);
    on<AutoPaySubscriptionRefreshed>(_onSubscriptionRefreshed);
    on<AutoPayCancelRequested>(_onCancelRequested);
    on<AutoPayPaymentMethodLinkRequested>(_onPaymentMethodLinkRequested);
    on<AutoPayPaymentsLoadRequested>(_onPaymentsLoadRequested);
  }

  final AutoPayRemoteDataSource dataSource;
  String? _idempotencyKey;

  static String _generateUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20, 32)}';
  }

  Future<void> _onLoadRequested(
    AutoPayLoadRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    if (!event.silent) {
      emit(
        state.copyWith(
          status: AutoPayStatus.loading,
          clearErrorMessage: true,
          clearInfoMessage: true,
          justUpdatedSubscription: false,
        ),
      );
    }

    try {
      AutoPaySubscriptionEntity? current;
      AutoPayManualRenewalEligibilityEntity? eligibility;
      AutoPayPlansResponseEntity? plansResp;
      bool hideAll = false;

      await Future.wait([
        dataSource.getCurrentSubscription().then((v) {
          current = v;
        }).catchError((e) {
          if (e is AutoPayException && e.hideAutoPay) hideAll = true;
          debugPrint('[AutoPayBloc] current error: $e');
        }),
        dataSource.getManualRenewalEligibility().then((v) {
          eligibility = v;
        }).catchError((e) {
          if (e is AutoPayException && e.hideAutoPay) hideAll = true;
          debugPrint('[AutoPayBloc] eligibility error: $e');
        }),
        dataSource.getPlans().then((v) {
          plansResp = v;
        }).catchError((e) {
          if (e is AutoPayException && e.hideAutoPay) hideAll = true;
          debugPrint('[AutoPayBloc] plans error: $e');
        }),
      ]);

      if (hideAll || (plansResp != null && !plansResp!.enabled)) {
        emit(
          state.copyWith(
            status: AutoPayStatus.ready,
            enabled: false,
            clearBlocked: true,
            plans: const [],
            clearCurrentSubscription: true,
            manualRenewalEligibility: eligibility,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          enabled: plansResp?.enabled ?? state.enabled,
          blocked: plansResp?.blocked,
          clearBlocked: plansResp != null && plansResp!.blocked == null,
          plans: plansResp?.plans ?? state.plans,
          currentSubscription: current,
          clearCurrentSubscription: current == null,
          manualRenewalEligibility: eligibility,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: e is AutoPayException ? e.message : e.toString(),
        ),
      );
    }
  }

  Future<void> _onPlanTermsRequested(
    AutoPayPlanTermsRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        clearSelectedQuote: true,
        clearTermsChangedQuote: true,
        clearErrorMessage: true,
      ),
    );
    try {
      final quote = await dataSource.getPlan(event.planId);
      _idempotencyKey = null;
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          selectedQuote: quote,
        ),
      );
    } on AutoPayException catch (e) {
      if (e.hideAutoPay) {
        emit(
          state.copyWith(
            status: AutoPayStatus.ready,
            enabled: false,
            errorMessage: e.message,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: AutoPayStatus.error,
            errorMessage: e.message,
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Failed to load plan terms. Please try again.',
        ),
      );
    }
  }

  Future<void> _onDirectCheckoutRequested(
    AutoPayDirectCheckoutRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        clearCheckoutSession: true,
        clearTermsChangedQuote: true,
        clearErrorMessage: true,
      ),
    );

    try {
      final quote = await dataSource.getPlan(event.planId);
      _idempotencyKey ??= _generateUuidV4();

      try {
        final session = await dataSource.createSubscription(
          membershipPlanId: quote.membershipPlanId,
          quoteHash: quote.quoteHash,
          termsVersion: quote.termsVersion,
          idempotencyKey: _idempotencyKey!,
        );
        emit(
          state.copyWith(
            status: AutoPayStatus.ready,
            checkoutSession: session,
          ),
        );
      } on AutoPayException catch (e) {
        if (!e.isBusy) {
          _idempotencyKey = null;
        }
        if (e.isTermsChanged && e.quoteMap != null) {
          final updatedQuote = AutoPayPlanModel.fromJson(e.quoteMap!);
          _idempotencyKey = _generateUuidV4();
          final session = await dataSource.createSubscription(
            membershipPlanId: updatedQuote.membershipPlanId,
            quoteHash: updatedQuote.quoteHash,
            termsVersion: updatedQuote.termsVersion,
            idempotencyKey: _idempotencyKey!,
          );
          emit(
            state.copyWith(
              status: AutoPayStatus.ready,
              checkoutSession: session,
            ),
          );
          return;
        }
        if (e.isAlreadySubscribed) {
          final subId = e.existingSubscriptionId;
          AutoPaySubscriptionEntity? current;
          try {
            current = subId != null && subId.isNotEmpty
                ? await dataSource.getSubscription(subId)
                : await dataSource.getCurrentSubscription();
          } catch (_) {}
          emit(
            state.copyWith(
              status: AutoPayStatus.ready,
              currentSubscription: current,
              infoMessage: e.message,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: AutoPayStatus.error,
            errorMessage: e.message,
          ),
        );
      }
    } on AutoPayException catch (e) {
      if (!e.isBusy) _idempotencyKey = null;
      emit(
        state.copyWith(
          status: e.hideAutoPay ? AutoPayStatus.ready : AutoPayStatus.error,
          enabled: e.hideAutoPay ? false : state.enabled,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Network error. Please tap again to retry safely.',
        ),
      );
    }
  }

  void _onTransientCleared(
    AutoPayTransientCleared event,
    Emitter<AutoPayState> emit,
  ) {
    emit(
      state.copyWith(
        clearSelectedQuote: true,
        clearTermsChangedQuote: true,
        clearCheckoutSession: true,
        clearPaymentMethodUrl: true,
        clearErrorMessage: true,
        clearInfoMessage: true,
        justUpdatedSubscription: false,
      ),
    );
  }

  Future<void> _onAuthorizeRequested(
    AutoPayAuthorizeRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    _idempotencyKey ??= _generateUuidV4();
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        clearCheckoutSession: true,
        clearTermsChangedQuote: true,
        clearErrorMessage: true,
      ),
    );

    try {
      final session = await dataSource.createSubscription(
        membershipPlanId: event.quote.membershipPlanId,
        quoteHash: event.quote.quoteHash,
        termsVersion: event.quote.termsVersion,
        idempotencyKey: _idempotencyKey!,
      );
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          checkoutSession: session,
        ),
      );
    } on AutoPayException catch (e) {
      if (!e.isBusy) {
        _idempotencyKey = null;
      }

      if (e.isTermsChanged && e.quoteMap != null) {
        final updatedQuote = AutoPayPlanModel.fromJson(e.quoteMap!);
        emit(
          state.copyWith(
            status: AutoPayStatus.ready,
            termsChangedQuote: updatedQuote,
            selectedQuote: updatedQuote,
            errorMessage: e.message,
          ),
        );
        return;
      }

      if (e.isAlreadySubscribed) {
        final subId = e.existingSubscriptionId;
        AutoPaySubscriptionEntity? current;
        try {
          current = subId != null && subId.isNotEmpty
              ? await dataSource.getSubscription(subId)
              : await dataSource.getCurrentSubscription();
        } catch (_) {}
        emit(
          state.copyWith(
            status: AutoPayStatus.ready,
            currentSubscription: current,
            clearSelectedQuote: true,
            infoMessage: e.message,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      // Keep _idempotencyKey so network retry reuses the same key.
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Network error. Tap Authorize to retry safely.',
        ),
      );
    }
  }

  Future<T> _retryNetworkOnly<T>(Future<T> Function() call) async {
    for (var attempt = 1;; attempt++) {
      try {
        return await call();
      } on AutoPayException {
        rethrow;
      } catch (_) {
        if (attempt >= 3) rethrow;
        await Future.delayed(Duration(seconds: attempt * 2));
      }
    }
  }

  Future<void> _onCheckoutSucceeded(
    AutoPayCheckoutSucceeded event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        isVerifying: true,
        clearCheckoutSession: true,
        clearErrorMessage: true,
      ),
    );

    try {
      var sub = await _retryNetworkOnly(
        () => dataSource.verifySubscription(
          subscriptionId: event.subscriptionId,
          razorpayPaymentId: event.razorpayPaymentId,
          razorpaySubscriptionId: event.razorpaySubscriptionId,
          razorpaySignature: event.razorpaySignature,
        ),
      );

      for (var i = 0; i < 10 && !sub.isFinal; i++) {
        await Future.delayed(const Duration(seconds: 3));
        sub = await dataSource.getSubscription(event.subscriptionId);
      }

      _idempotencyKey = null;
      AutoPayManualRenewalEligibilityEntity? eligibility;
      try {
        eligibility = await dataSource.getManualRenewalEligibility();
      } catch (_) {}

      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          isVerifying: false,
          currentSubscription: sub,
          manualRenewalEligibility: eligibility,
          clearSelectedQuote: true,
          justUpdatedSubscription: true,
          infoMessage: sub.isFinal
              ? 'AutoPay updated.'
              : 'Confirming your authorization...',
        ),
      );
    } on AutoPayException catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          isVerifying: false,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          isVerifying: false,
          errorMessage:
              'We are checking your payment. Please refresh in a moment.',
        ),
      );
    }
  }

  Future<void> _onCheckoutFailed(
    AutoPayCheckoutFailed event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        clearCheckoutSession: true,
      ),
    );
    try {
      final sub = await dataSource.getSubscription(event.subscriptionId);
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          currentSubscription: sub,
          errorMessage: event.errorMessage,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          errorMessage: event.errorMessage ?? 'Checkout was not completed.',
        ),
      );
    }
  }

  Future<void> _onSubscriptionRefreshed(
    AutoPaySubscriptionRefreshed event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(state.copyWith(status: AutoPayStatus.busy, clearErrorMessage: true));
    try {
      final sub = await dataSource.getSubscription(event.subscriptionId);
      AutoPayManualRenewalEligibilityEntity? eligibility;
      try {
        eligibility = await dataSource.getManualRenewalEligibility();
      } catch (_) {}
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          currentSubscription: sub,
          manualRenewalEligibility: eligibility,
          justUpdatedSubscription: true,
        ),
      );
    } on AutoPayException catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Failed to refresh subscription status.',
        ),
      );
    }
  }

  Future<void> _onCancelRequested(
    AutoPayCancelRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(state.copyWith(status: AutoPayStatus.busy, clearErrorMessage: true));
    try {
      final sub = await dataSource.cancelSubscription(
        event.subscriptionId,
        reason: event.reason,
      );
      AutoPayManualRenewalEligibilityEntity? eligibility;
      try {
        eligibility = await dataSource.getManualRenewalEligibility();
      } catch (_) {}
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          currentSubscription: sub,
          manualRenewalEligibility: eligibility,
          justUpdatedSubscription: true,
          infoMessage:
              'No further automatic payments will be taken after cancellation takes effect.',
        ),
      );
    } on AutoPayException catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Failed to cancel AutoPay. Please try again.',
        ),
      );
    }
  }

  Future<void> _onPaymentMethodLinkRequested(
    AutoPayPaymentMethodLinkRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AutoPayStatus.busy,
        clearPaymentMethodUrl: true,
        clearErrorMessage: true,
      ),
    );
    try {
      final url = await dataSource.getPaymentMethodLink(event.subscriptionId);
      if (url.isEmpty) {
        emit(
          state.copyWith(
            status: AutoPayStatus.error,
            errorMessage: 'Payment method update link is unavailable.',
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          status: AutoPayStatus.ready,
          paymentMethodUrl: url,
        ),
      );
    } on AutoPayException catch (e) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AutoPayStatus.error,
          errorMessage: 'Failed to get payment method update link.',
        ),
      );
    }
  }

  Future<void> _onPaymentsLoadRequested(
    AutoPayPaymentsLoadRequested event,
    Emitter<AutoPayState> emit,
  ) async {
    emit(state.copyWith(isLoadingPayments: true, clearErrorMessage: true));
    try {
      final page = await dataSource.getPayments(page: event.page);
      final updated = event.loadMore
          ? [...state.payments, ...page.items]
          : page.items;
      emit(
        state.copyWith(
          isLoadingPayments: false,
          payments: updated,
          paymentsPage: page.currentPage,
          paymentsLastPage: page.lastPage,
        ),
      );
    } on AutoPayException catch (e) {
      emit(
        state.copyWith(
          isLoadingPayments: false,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoadingPayments: false,
          errorMessage: 'Failed to load AutoPay payment history.',
        ),
      );
    }
  }
}
