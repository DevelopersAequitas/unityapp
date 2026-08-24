import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_speaker_submissions_usecase.dart';
import '../../domain/usecases/submit_speaker_application_usecase.dart';
import 'speaker_event.dart';
import 'speaker_state.dart';

class SpeakerBloc extends Bloc<SpeakerEvent, SpeakerState> {
  final GetSpeakerSubmissionsUseCase getSpeakerSubmissionsUseCase;
  final SubmitSpeakerApplicationUseCase submitSpeakerApplicationUseCase;

  SpeakerBloc({
    required this.getSpeakerSubmissionsUseCase,
    required this.submitSpeakerApplicationUseCase,
  }) : super(const SpeakerState()) {
    on<FetchSpeakerSubmissionsEvent>(_onFetchSubmissions);
    on<SubmitSpeakerApplicationEvent>(_onSubmitApplication);
    on<ResetSpeakerFormEvent>(_onResetForm);
  }

  Future<void> _onFetchSubmissions(
    FetchSpeakerSubmissionsEvent event,
    Emitter<SpeakerState> emit,
  ) async {
    emit(state.copyWith(isLoadingHistory: true, error: null));
    try {
      final list = await getSpeakerSubmissionsUseCase();
      emit(state.copyWith(isLoadingHistory: false, submissions: list));
    } catch (e) {
      emit(state.copyWith(
        isLoadingHistory: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onSubmitApplication(
    SubmitSpeakerApplicationEvent event,
    Emitter<SpeakerState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, error: null, submissionSuccess: false));
    try {
      final result = await submitSpeakerApplicationUseCase(
        submission: event.submission,
        imageFile: event.imageFile,
      );
      final msg = result['message']?.toString() ?? 'Speaker application submitted successfully.';
      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: true,
        successMessage: msg,
      ));
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        submissionSuccess: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  void _onResetForm(
    ResetSpeakerFormEvent event,
    Emitter<SpeakerState> emit,
  ) {
    emit(state.copyWith(
      isSubmitting: false,
      submissionSuccess: false,
      error: null,
      successMessage: null,
    ));
  }
}
