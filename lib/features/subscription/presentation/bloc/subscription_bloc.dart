import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/subscription/domain/entities/subscription_history.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/features/subscription/domain/usecases/get_subscription_plans_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/get_subscription_history_usecase.dart';
import 'package:unity/features/subscription/domain/usecases/start_checkout_usecase.dart';
import 'package:unity/features/subscription/data/datasources/subscription_remote_datasource.dart';
import 'package:unity/features/subscription/data/repositories_impl/subscription_repository_impl.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_event.dart';
import 'package:unity/features/subscription/presentation/bloc/subscription_state.dart';

class SubscriptionBloc extends Bloc<SubscriptionEvent, SubscriptionState> {
  final GetSubscriptionPlansUseCase getSubscriptionPlansUseCase;
  final GetSubscriptionHistoryUseCase getSubscriptionHistoryUseCase;
  final StartCheckoutUseCase startCheckoutUseCase;

  static SubscriptionBloc create() {
    final dataSource = SubscriptionRemoteDataSourceImpl();
    final repository = SubscriptionRepositoryImpl(remoteDataSource: dataSource);
    return SubscriptionBloc(
      getSubscriptionPlansUseCase: GetSubscriptionPlansUseCase(repository),
      getSubscriptionHistoryUseCase: GetSubscriptionHistoryUseCase(repository),
      startCheckoutUseCase: StartCheckoutUseCase(repository),
    );
  }

  SubscriptionBloc({
    required this.getSubscriptionPlansUseCase,
    required this.getSubscriptionHistoryUseCase,
    required this.startCheckoutUseCase,
  }) : super(const SubscriptionInitial()) {
    on<FetchSubscriptionPlansEvent>(_onFetchSubscriptionPlans);
    on<StartCheckoutEvent>(_onStartCheckout);
  }

  Future<void> _onFetchSubscriptionPlans(
    FetchSubscriptionPlansEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    emit(const SubscriptionLoading());
    try {
      final results = await Future.wait([
        getSubscriptionPlansUseCase(),
        getSubscriptionHistoryUseCase().catchError((_) => <SubscriptionHistory>[]),
      ]);
      
      final plans = results[0] as List<SubscriptionPlan>;
      final history = results[1] as List<SubscriptionHistory>;
      
      if (isClosed) return;
      emit(SubscriptionPlansLoaded(plans, history: history));
    } catch (e) {
      if (isClosed) return;
      final message = e.toString().replaceAll('Exception: ', '').trim();
      emit(SubscriptionError(message));
    }
  }

  Future<void> _onStartCheckout(
    StartCheckoutEvent event,
    Emitter<SubscriptionState> emit,
  ) async {
    final currentPlans = state is SubscriptionPlansLoaded
        ? (state as SubscriptionPlansLoaded).plans
        : (state is SubscriptionCheckoutLoading
            ? (state as SubscriptionCheckoutLoading).plans
            : (state is SubscriptionCheckoutError
                ? (state as SubscriptionCheckoutError).plans
                : (state is SubscriptionCheckoutSuccess
                    ? (state as SubscriptionCheckoutSuccess).plans
                    : const <SubscriptionPlan>[])));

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
}
