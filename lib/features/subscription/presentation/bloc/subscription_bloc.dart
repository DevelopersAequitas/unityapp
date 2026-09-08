import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/usecases/get_subscription_plans_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/get_subscription_history_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/start_checkout_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/create_payment_order_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/verify_payment_usecase.dart';
import 'package:unity/features/subscription/data/datasources/subscription_remote_datasource.dart';
import 'package:unity/features/subscription/data/repositories_impl/subscription_repository_impl.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';

class SubscriptionBloc extends Bloc<SubscriptionEvent, SubscriptionState> {
  final GetSubscriptionPlansUseCase getSubscriptionPlansUseCase;
  final GetSubscriptionHistoryUseCase getSubscriptionHistoryUseCase;
  final StartCheckoutUseCase startCheckoutUseCase;
  final CreatePaymentOrderUseCase createPaymentOrderUseCase;
  final VerifyPaymentUseCase verifyPaymentUseCase;

  static SubscriptionBloc create() {
    final dataSource = SubscriptionRemoteDataSourceImpl();
    final repository = SubscriptionRepositoryImpl(remoteDataSource: dataSource);
    return SubscriptionBloc(
      getSubscriptionPlansUseCase: GetSubscriptionPlansUseCase(repository),
      getSubscriptionHistoryUseCase: GetSubscriptionHistoryUseCase(repository),
      startCheckoutUseCase: StartCheckoutUseCase(repository),
      createPaymentOrderUseCase: CreatePaymentOrderUseCase(repository),
      verifyPaymentUseCase: VerifyPaymentUseCase(repository),
    );
  }

  SubscriptionBloc({
    required this.getSubscriptionPlansUseCase,
    required this.getSubscriptionHistoryUseCase,
    required this.startCheckoutUseCase,
    required this.createPaymentOrderUseCase,
    required this.verifyPaymentUseCase,
  }) : super(const SubscriptionInitial()) {
    on<FetchSubscriptionPlansEvent>(_onFetchSubscriptionPlans);
    on<StartCheckoutEvent>(_onStartCheckout);
    on<CreatePaymentOrderEvent>(_onCreatePaymentOrder);
    on<VerifyPaymentEvent>(_onVerifyPayment);
    on<FetchSubscriptionHistoryEvent>(_onFetchSubscriptionHistory);
  }

  List<SubscriptionPlan> _getCurrentPlans() {
    if (state is SubscriptionPlansLoaded) {
      return (state as SubscriptionPlansLoaded).plans;
    } else if (state is SubscriptionCheckoutLoading) {
      return (state as SubscriptionCheckoutLoading).plans;
    } else if (state is SubscriptionCheckoutError) {
      return (state as SubscriptionCheckoutError).plans;
    } else if (state is SubscriptionCheckoutSuccess) {
      return (state as SubscriptionCheckoutSuccess).plans;
    } else if (state is PaymentOrderCreatedState) {
      return (state as PaymentOrderCreatedState).plans;
    } else if (state is PaymentVerifyingState) {
      return (state as PaymentVerifyingState).plans;
    } else if (state is PaymentSuccessState) {
      return (state as PaymentSuccessState).plans;
    } else if (state is PaymentFailureState) {
      return (state as PaymentFailureState).plans;
    }
    return const <SubscriptionPlan>[];
  }

  static List<SubscriptionPlan>? _cachedPlans;
  static List<SubscriptionHistory>? _cachedHistory;

  static void clearCache() {
    _cachedPlans = null;
    _cachedHistory = null;
  }

  Future<void> _onFetchSubscriptionPlans(
    FetchSubscriptionPlansEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    // 1. Instant render if cached plans exist
    if (_cachedPlans != null && _cachedPlans!.isNotEmpty) {
      emit(SubscriptionPlansLoaded(_cachedPlans!, history: _cachedHistory));
    } else {
      emit(const SubscriptionLoading());
    }

    try {
      // 2. Fetch plans & history concurrently without blocking plans on history
      final historyFuture = getSubscriptionHistoryUseCase()
          .timeout(const Duration(seconds: 4))
          .catchError((_) => _cachedHistory ?? <SubscriptionHistory>[]);

      final plans = await getSubscriptionPlansUseCase();
      _cachedPlans = plans;

      if (isClosed) return;
      // Emit immediately so plans are shown with zero delay
      emit(SubscriptionPlansLoaded(plans, history: _cachedHistory));

      // 3. Receive history and update state seamlessly
      final history = await historyFuture;
      _cachedHistory = history;

      if (isClosed) return;
      emit(SubscriptionPlansLoaded(plans, history: history));
    } catch (e) {
      if (isClosed) return;
      if (_cachedPlans == null || _cachedPlans!.isEmpty) {
        final message = e.toString().replaceAll('Exception: ', '').trim();
        emit(SubscriptionError(message));
      }
    }
  }

  Future<void> _onFetchSubscriptionHistory(
    FetchSubscriptionHistoryEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    final currentPlans = _getCurrentPlans().isNotEmpty ? _getCurrentPlans() : (_cachedPlans ?? const <SubscriptionPlan>[]);
    try {
      final history = await getSubscriptionHistoryUseCase().timeout(const Duration(seconds: 4));
      _cachedHistory = history;
      if (isClosed) return;
      emit(SubscriptionPlansLoaded(currentPlans, history: history));
    } catch (e) {
      if (isClosed) return;
      // Keep plans loaded
      emit(SubscriptionPlansLoaded(currentPlans, history: _cachedHistory));
    }
  }

  Future<void> _onStartCheckout(
    StartCheckoutEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    final currentPlans = _getCurrentPlans();
    emit(SubscriptionCheckoutLoading(currentPlans));
    try {
      final checkoutUrl = await startCheckoutUseCase(event.planCode, phone: event.phone);
      if (isClosed) return;
      emit(SubscriptionCheckoutSuccess(checkoutUrl: checkoutUrl, plans: currentPlans));
    } catch (e) {
      if (isClosed) return;
      final message = e.toString().replaceAll('Exception: ', '').trim();
      emit(SubscriptionCheckoutError(message: message, plans: currentPlans));
    }
  }

  Future<void> _onCreatePaymentOrder(
    CreatePaymentOrderEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    final currentPlans = _getCurrentPlans();
    emit(SubscriptionCheckoutLoading(currentPlans));
    try {
      final orderData = await createPaymentOrderUseCase(event.membershipPlanId);
      if (isClosed) return;
      emit(PaymentOrderCreatedState(orderData: orderData, plans: currentPlans));
    } catch (e) {
      if (isClosed) return;
      final message = e.toString().replaceAll('Exception: ', '').trim();
      emit(PaymentFailureState(message: message, plans: currentPlans));
    }
  }

  Future<void> _onVerifyPayment(
    VerifyPaymentEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    final currentPlans = _getCurrentPlans();
    emit(PaymentVerifyingState(currentPlans));
    try {
      final responseData = await verifyPaymentUseCase(
        razorpayOrderId: event.razorpayOrderId,
        razorpayPaymentId: event.razorpayPaymentId,
        razorpaySignature: event.razorpaySignature,
      );
      if (isClosed) return;
      emit(PaymentSuccessState(responseData: responseData, plans: currentPlans));
    } catch (e) {
      if (isClosed) return;
      final message = e.toString().replaceAll('Exception: ', '').trim();
      emit(PaymentFailureState(message: message, plans: currentPlans));
    }
  }
}
