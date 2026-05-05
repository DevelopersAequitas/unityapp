import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_history_usecase.dart';
import 'impact_history_event.dart';
import 'impact_history_state.dart';

class ImpactHistoryBloc extends Bloc<ImpactHistoryEvent, ImpactHistoryState> {
  final GetImpactHistoryUseCase getImpactHistoryUseCase;

  ImpactHistoryBloc({required this.getImpactHistoryUseCase})
    : super(ImpactHistoryInitial()) {
    on<FetchImpactHistory>((event, emit) async {
      emit(ImpactHistoryLoading());
      try {
        final items = await getImpactHistoryUseCase();
        emit(ImpactHistoryLoaded(items));
      } catch (e) {
        emit(ImpactHistoryError(e.toString()));
      }
    });
  }
}
