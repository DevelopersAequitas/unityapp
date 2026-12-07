import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/create_membership_payment_order_usecase.dart';
import '../../domain/usecases/get_membership_plans_usecase.dart';
import '../../domain/usecases/get_subscription_history_usecase.dart';
import '../../domain/usecases/initiate_plan_checkout_usecase.dart';
import '../../domain/usecases/verify_checkout_status_usecase.dart';
import '../../domain/usecases/verify_membership_payment_usecase.dart';
import 'membership_event.dart';
import 'membership_state.dart';

class MembershipBloc extends Bloc<MembershipEvent, MembershipState> {
  final GetMembershipPlansUseCase getMembershipPlansUseCase;
  final CreateMembershipPaymentOrderUseCase?
  createMembershipPaymentOrderUseCase;
  final VerifyMembershipPaymentUseCase? verifyMembershipPaymentUseCase;
  final InitiatePlanCheckoutUseCase initiatePlanCheckoutUseCase;
  final VerifyCheckoutStatusUseCase verifyCheckoutStatusUseCase;
  final GetSubscriptionHistoryUseCase getSubscriptionHistoryUseCase;

  MembershipBloc({
    required this.getMembershipPlansUseCase,
    this.createMembershipPaymentOrderUseCase,
    this.verifyMembershipPaymentUseCase,
    required this.initiatePlanCheckoutUseCase,
    required this.verifyCheckoutStatusUseCase,
    required this.getSubscriptionHistoryUseCase,
  }) : super(const MembershipState()) {
    on<MembershipPlansFetchRequested>(_onFetchPlans);
    on<MembershipPlanSelected>((event, emit) {
      emit(state.copyWith(selectedPlan: event.plan));
    });
    on<MembershipCreatePaymentOrderRequested>(_onCreatePaymentOrder);
    on<MembershipVerifyPaymentRequested>(_onVerifyPayment);
    on<MembershipCheckoutInitiated>(_onInitiateCheckout);
    on<MembershipCheckoutStatusVerified>(_onVerifyStatus);
    on<MembershipHistoryFetchRequested>(_onFetchHistory);
  }

  Future<void> _onFetchPlans(
    MembershipPlansFetchRequested event,
    Emitter<MembershipState> emit,
  ) async {
    emit(state.copyWith(status: MembershipStatus.loading));
    try {
      final plans = await getMembershipPlansUseCase();
      final defaultPlan =
          plans.where((p) => p.isPopular).firstOrNull ?? plans.firstOrNull;
      emit(
        state.copyWith(
          status: MembershipStatus.loaded,
          plans: plans,
          selectedPlan: defaultPlan,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MembershipStatus.error,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onCreatePaymentOrder(
    MembershipCreatePaymentOrderRequested event,
    Emitter<MembershipState> emit,
  ) async {
    if (createMembershipPaymentOrderUseCase == null) {
      add(MembershipCheckoutInitiated(event.membershipPlanId));
      return;
    }
    emit(state.copyWith(status: MembershipStatus.creatingOrder));
    try {
      final order = await createMembershipPaymentOrderUseCase!(
        membershipPlanId: event.membershipPlanId,
        gstNumber: event.gstNumber,
      );
      emit(
        state.copyWith(
          status: MembershipStatus.orderReady,
          paymentOrder: order,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MembershipStatus.error,
          errorMessage:
              'Failed to create membership order: ${e.toString().replaceFirst('Exception: ', '')}',
        ),
      );
    }
  }

  Future<void> _onVerifyPayment(
    MembershipVerifyPaymentRequested event,
    Emitter<MembershipState> emit,
  ) async {
    if (verifyMembershipPaymentUseCase == null) return;
    emit(state.copyWith(status: MembershipStatus.verifying));
    try {
      final subStatus = await verifyMembershipPaymentUseCase!(
        orderId: event.orderId,
        paymentId: event.paymentId,
        signature: event.signature,
        gstNumber: event.gstNumber,
      );
      emit(
        state.copyWith(
          status: MembershipStatus.verificationSuccess,
          subscriptionStatus: subStatus,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MembershipStatus.verificationFailed,
          errorMessage:
              'Payment verification failed: ${e.toString().replaceFirst('Exception: ', '')}',
        ),
      );
    }
  }

  Future<void> _onInitiateCheckout(
    MembershipCheckoutInitiated event,
    Emitter<MembershipState> emit,
  ) async {
    emit(state.copyWith(status: MembershipStatus.checkoutLoading));
    try {
      final session = await initiatePlanCheckoutUseCase(event.planCode);
      emit(
        state.copyWith(
          status: MembershipStatus.checkoutReady,
          checkoutSession: session,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: MembershipStatus.error,
          errorMessage: 'Unable to start checkout. Please try again.',
        ),
      );
    }
  }

  Future<void> _onVerifyStatus(
    MembershipCheckoutStatusVerified event,
    Emitter<MembershipState> emit,
  ) async {
    emit(state.copyWith(status: MembershipStatus.verifying));

    const maxAttempts = 8;
    const delayBetweenAttempts = Duration(milliseconds: 2000);

    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final status = await verifyCheckoutStatusUseCase(event.hostedPageId);
        if (status.isSuccessful) {
          emit(
            state.copyWith(
              status: MembershipStatus.verificationSuccess,
              subscriptionStatus: status,
            ),
          );
          return;
        }

        if (attempt < maxAttempts) {
          await Future.delayed(delayBetweenAttempts);
        } else {
          emit(
            state.copyWith(
              status: MembershipStatus.verificationFailed,
              subscriptionStatus: status,
              errorMessage:
                  'Payment is being processed by the gateway and will reflect shortly.',
            ),
          );
        }
      } catch (e) {
        if (attempt < maxAttempts) {
          await Future.delayed(delayBetweenAttempts);
        } else {
          emit(
            state.copyWith(
              status: MembershipStatus.verificationFailed,
              errorMessage: 'Could not verify payment status with gateway.',
            ),
          );
        }
      }
    }
  }

  Future<void> _onFetchHistory(
    MembershipHistoryFetchRequested event,
    Emitter<MembershipState> emit,
  ) async {
    try {
      final history = await getSubscriptionHistoryUseCase();
      emit(state.copyWith(history: history));
    } catch (_) {}
  }
}
