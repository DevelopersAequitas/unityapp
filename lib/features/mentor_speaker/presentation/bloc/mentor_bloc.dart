import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_mentor_submissions_usecase.dart';
import '../../domain/usecases/submit_mentor_application_usecase.dart';
import 'mentor_event.dart';
import 'mentor_state.dart';

class MentorBloc extends Bloc<MentorEvent, MentorState> {
  final GetMentorSubmissionsUseCase getMentorSubmissionsUseCase;
  final SubmitMentorApplicationUseCase submitMentorApplicationUseCase;

  MentorBloc({
    required this.getMentorSubmissionsUseCase,
    required this.submitMentorApplicationUseCase,
  }) : super(const MentorState()) {
    on<FetchMentorSubmissionsEvent>(_onFetchSubmissions);
    on<SubmitMentorApplicationEvent>(_onSubmitApplication);
    on<ResetMentorFormEvent>(_onResetForm);
  }

  Future<void> _onFetchSubmissions(
    FetchMentorSubmissionsEvent event,
    Emitter<MentorState> emit,
  ) async {
    emit(state.copyWith(isLoadingHistory: true, error: null));
    try {
      final list = await getMentorSubmissionsUseCase();
      emit(state.copyWith(isLoadingHistory: false, submissions: list));
    } catch (e) {
      emit(state.copyWith(
        isLoadingHistory: false,
        error: e.toString().replaceAll('Exception: ', ''),
      ));
    }
  }

  Future<void> _onSubmitApplication(
    SubmitMentorApplicationEvent event,
    Emitter<MentorState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, error: null, submissionSuccess: false));
    try {
      final result = await submitMentorApplicationUseCase(event.submission);
      final msg = result['message']?.toString() ?? 'Mentor application submitted successfully.';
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
    ResetMentorFormEvent event,
    Emitter<MentorState> emit,
  ) {
    emit(state.copyWith(
      isSubmitting: false,
      submissionSuccess: false,
      error: null,
      successMessage: null,
    ));
  }
}
