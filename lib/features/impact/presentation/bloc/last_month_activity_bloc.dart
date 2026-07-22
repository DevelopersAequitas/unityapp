import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';
import 'last_month_activity_event.dart';
import 'last_month_activity_state.dart';

class LastMonthActivityBloc extends Bloc<LastMonthActivityEvent, LastMonthActivityState> {
  final ImpactRepository impactRepository;

  LastMonthActivityBloc({required this.impactRepository}) : super(LastMonthActivityInitial()) {
    on<FetchLastMonthActivity>(_onFetchLastMonthActivity);
  }

  Future<void> _onFetchLastMonthActivity(
    FetchLastMonthActivity event,
    Emitter<LastMonthActivityState> emit,
  ) async {
    emit(LastMonthActivityLoading());
    try {
      final activityModel = await impactRepository.getLastMonthActivity();
      emit(LastMonthActivityLoaded(activityModel));
    } catch (e) {
      emit(LastMonthActivityError(e.toString()));
    }
  }
}
