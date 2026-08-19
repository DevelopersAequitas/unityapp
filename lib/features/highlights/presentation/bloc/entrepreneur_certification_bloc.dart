import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/highlights/domain/usecases/get_entrepreneur_certification_questions_usecase.dart';
import 'package:unity/features/highlights/domain/usecases/submit_entrepreneur_certification_usecase.dart';
import 'package:unity/features/highlights/presentation/bloc/entrepreneur_certification_event.dart';
import 'package:unity/features/highlights/presentation/bloc/entrepreneur_certification_state.dart';

class EntrepreneurCertificationBloc
    extends Bloc<EntrepreneurCertificationEvent, EntrepreneurCertificationState> {
  final GetEntrepreneurCertificationQuestionsUseCase getQuestionsUseCase;
  final SubmitEntrepreneurCertificationUseCase submitCertificationUseCase;

  EntrepreneurCertificationBloc({
    required this.getQuestionsUseCase,
    required this.submitCertificationUseCase,
  }) : super(const EntrepreneurCertificationState()) {
    on<LoadCertificationQuestionsEvent>(_onLoadQuestions);
    on<AnswerQuestionEvent>(_onAnswerQuestion);
    on<ChangePageEvent>(_onChangePage);
    on<SubmitCertificationEvent>(_onSubmitCertification);
  }

  Future<void> _onLoadQuestions(
    LoadCertificationQuestionsEvent event,
    Emitter<EntrepreneurCertificationState> emit,
  ) async {
    emit(state.copyWith(status: CertificationStatus.loadingQuestions));
    try {
      final questions = await getQuestionsUseCase();
      emit(state.copyWith(
        status: CertificationStatus.ready,
        questions: questions,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CertificationStatus.ready,
        errorMessage: 'Failed to load questions: ${e.toString()}',
      ));
    }
  }

  void _onAnswerQuestion(
    AnswerQuestionEvent event,
    Emitter<EntrepreneurCertificationState> emit,
  ) {
    final updatedAnswers = Map<String, String>.from(state.answers);
    updatedAnswers[event.field] = event.answer;
    emit(state.copyWith(answers: updatedAnswers));
  }

  void _onChangePage(
    ChangePageEvent event,
    Emitter<EntrepreneurCertificationState> emit,
  ) {
    emit(state.copyWith(currentPage: event.pageIndex));
  }

  Future<void> _onSubmitCertification(
    SubmitCertificationEvent event,
    Emitter<EntrepreneurCertificationState> emit,
  ) async {
    emit(state.copyWith(
      status: CertificationStatus.submitting,
      errorMessage: null,
    ));

    try {
      final result = await submitCertificationUseCase(
        fullName: event.fullName,
        businessName: event.businessName,
        email: event.email,
        contactNo: event.contactNo,
        answers: state.answers,
      );

      emit(state.copyWith(
        status: CertificationStatus.success,
        result: result,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: CertificationStatus.error,
        errorMessage: e.toString().replaceAll('Exception:', '').trim(),
      ));
    }
  }
}
