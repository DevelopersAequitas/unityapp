import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_actions_usecase.dart';
import 'package:unity/features/impact/domain/usecases/get_my_impacts_usecase.dart';
import 'package:unity/features/impact/domain/usecases/submit_impact_usecase.dart';
import 'my_impacts_event.dart';
import 'my_impacts_state.dart';

class MyImpactsBloc extends Bloc<MyImpactsEvent, MyImpactsState> {
  final GetImpactActionsUseCase getImpactActionsUseCase;
  final GetMyImpactsUseCase getMyImpactsUseCase;
  final SubmitImpactUseCase submitImpactUseCase;

  MyImpactsBloc({
    required this.getImpactActionsUseCase,
    required this.getMyImpactsUseCase,
    required this.submitImpactUseCase,
  }) : super(const MyImpactsState()) {
    on<FetchImpactActionsEvent>(_onFetchImpactActions);
    on<FetchMyImpactsEvent>(_onFetchMyImpacts);
    on<SubmitImpactEvent>(_onSubmitImpact);
  }

  Future<void> _onFetchImpactActions(
    FetchImpactActionsEvent event,
    Emitter<MyImpactsState> emit,
  ) async {
    emit(state.copyWith(isLoadingActions: true, actionsError: null));
    try {
      final actions = await getImpactActionsUseCase();
      emit(state.copyWith(
        isLoadingActions: false,
        actions: actions,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingActions: false,
        actionsError: e.toString(),
      ));
    }
  }

  Future<void> _onFetchMyImpacts(
    FetchMyImpactsEvent event,
    Emitter<MyImpactsState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(isLoadingImpacts: true, impactsError: null));
    }
    try {
      final response = await getMyImpactsUseCase(page: 1);
      emit(state.copyWith(
        isLoadingImpacts: false,
        myImpacts: response.items,
        totalLifeImpacted: response.totalLifeImpacted,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoadingImpacts: false,
        impactsError: e.toString(),
      ));
    }
  }

  Future<void> _onSubmitImpact(
    SubmitImpactEvent event,
    Emitter<MyImpactsState> emit,
  ) async {
    emit(state.copyWith(
      isSubmitting: true,
      submitSuccess: false,
      submitError: null,
      submitMessage: null,
    ));
    try {
      final result = await submitImpactUseCase(
        dateIso: event.dateIso,
        action: event.action,
        impactedPeerId: event.impactedPeerId,
        storyToShare: event.storyToShare,
        additionalRemarks: event.additionalRemarks,
      );

      final message = (result['message']?.toString().trim().isNotEmpty ?? false)
          ? result['message'].toString()
          : 'Impact submitted successfully';

      emit(state.copyWith(
        isSubmitting: false,
        submitSuccess: true,
        submitMessage: message,
      ));

      // Trigger automatic reload of impacts
      add(const FetchMyImpactsEvent(silent: true));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        submitSuccess: false,
        submitError: e.toString(),
      ));
    }
  }
}
