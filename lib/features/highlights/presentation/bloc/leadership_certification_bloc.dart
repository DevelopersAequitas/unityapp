import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/highlights/domain/usecases/get_leadership_certification_questions_usecase.dart';
import 'package:unity/features/highlights/domain/usecases/submit_leadership_certification_usecase.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_event.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_state.dart';

class LeadershipCertificationBloc
    extends Bloc<LeadershipCertificationEvent, LeadershipCertificationState> {
  final GetLeadershipCertificationQuestionsUseCase getQuestionsUseCase;
  final SubmitLeadershipCertificationUseCase submitCertificationUseCase;

  LeadershipCertificationBloc({
    required this.getQuestionsUseCase,
    required this.submitCertificationUseCase,
  }) : super(const LeadershipCertificationState()) {
    on<LoadLeadershipQuestionsEvent>(_onLoadQuestions);
    on<AnswerLeadershipQuestionEvent>(_onAnswerQuestion);
    on<ChangeLeadershipPageEvent>(_onChangePage);
    on<SubmitLeadershipCertificationEvent>(_onSubmitCertification);
  }

  Future<void> _onLoadQuestions(
    LoadLeadershipQuestionsEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) async {
    emit(state.copyWith(status: LeadershipCertificationStatus.loadingQuestions));
    try {
      final questions = await getQuestionsUseCase();
      emit(state.copyWith(
        status: LeadershipCertificationStatus.ready,
        questions: questions,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LeadershipCertificationStatus.ready,
        errorMessage: 'Failed to load questions: ${e.toString()}',
      ));
    }
  }

  void _onAnswerQuestion(
    AnswerLeadershipQuestionEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) {
    final updatedAnswers = Map<String, String>.from(state.answers);
    updatedAnswers[event.field] = event.answer;
    emit(state.copyWith(answers: updatedAnswers));
  }

  void _onChangePage(
    ChangeLeadershipPageEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) {
    emit(state.copyWith(currentPage: event.pageIndex));
  }

  Future<void> _onSubmitCertification(
    SubmitLeadershipCertificationEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) async {
    emit(state.copyWith(
      status: LeadershipCertificationStatus.submitting,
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
        status: LeadershipCertificationStatus.success,
        result: result,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LeadershipCertificationStatus.error,
        errorMessage: e.toString().replaceAll('Exception:', '').trim(),
      ));
    }
  }
}
