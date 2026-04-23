import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leadership_form/domain/usecases/get_leadership_form_history.dart';
import 'package:unity/features/leadership_form/presentation/bloc/leadership_form_state_event.dart';

class LeadershipFormBloc extends Bloc<LeadershipFormEvent, LeadershipFormState> {
  final GetLeadershipFormHistory _getHistory;

  LeadershipFormBloc({required GetLeadershipFormHistory getHistory}) 
    : _getHistory = getHistory, 
      super(LeadershipFormInitial()) {
    on<LoadLeadershipFormHistory>(_onLoadHistory);
  }

  Future<void> _onLoadHistory(LoadLeadershipFormHistory event, Emitter<LeadershipFormState> emit) async {
    emit(LeadershipFormLoading());
    try {
      final submissions = await _getHistory();
      emit(LeadershipFormLoaded(submissions));
    } catch (e) {
      emit(LeadershipFormError(e.toString()));
    }
  }
}
