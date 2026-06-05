import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';
import 'gratitude_script_event.dart';
import 'gratitude_script_state.dart';
import 'package:share_plus/share_plus.dart';

class GratitudeScriptBloc extends Bloc<GratitudeScriptEvent, GratitudeScriptState> {
  final ImpactRepository impactRepository;

  GratitudeScriptBloc({required this.impactRepository}) : super(GratitudeScriptInitial()) {
    on<FetchGratitudeScript>(_onFetchGratitudeScript);
    on<ShareGratitudeScript>(_onShareGratitudeScript);
  }

  Future<void> _onFetchGratitudeScript(
    FetchGratitudeScript event,
    Emitter<GratitudeScriptState> emit,
  ) async {
    emit(GratitudeScriptLoading());
    try {
      final scriptModel = await impactRepository.getMonthlyImpactScript();
      emit(GratitudeScriptLoaded(scriptModel));
    } catch (e) {
      emit(GratitudeScriptError(e.toString()));
    }
  }

  Future<void> _onShareGratitudeScript(
    ShareGratitudeScript event,
    Emitter<GratitudeScriptState> emit,
  ) async {
    try {
      await SharePlus.instance.share(
        ShareParams(text: event.text),
      );
    } catch (e) {
      // Handle error if needed
    }
  }
}
