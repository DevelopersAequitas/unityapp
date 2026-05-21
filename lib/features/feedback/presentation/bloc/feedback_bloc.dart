import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/feedback/domain/entities/feedback_category.dart';
import 'package:unity/features/feedback/domain/usecases/submit_feedback_usecase.dart';
import 'package:unity/features/feedback/domain/usecases/get_feedback_categories_usecase.dart';
import 'package:unity/features/feedback/domain/usecases/check_feedback_submitted_usecase.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_event.dart';
import 'package:unity/features/feedback/presentation/bloc/feedback_state.dart';

class FeedbackBloc extends Bloc<FeedbackEvent, FeedbackState> {
  final SubmitFeedbackUseCase submitFeedbackUseCase;
  final GetFeedbackCategoriesUseCase getFeedbackCategoriesUseCase;
  final CheckFeedbackSubmittedUseCase checkFeedbackSubmittedUseCase;

  FeedbackBloc({
    required this.submitFeedbackUseCase,
    required this.getFeedbackCategoriesUseCase,
    required this.checkFeedbackSubmittedUseCase,
  }) : super(const FeedbackInitial()) {
    on<PreloadFeedbackCategoriesEvent>(_onPreloadCategories);
    on<CheckFeedbackStatusEvent>(_onCheckStatus);
    on<SubmitFeedbackEvent>(_onSubmitFeedback);
  }

  Future<void> _onPreloadCategories(
    PreloadFeedbackCategoriesEvent event,
    Emitter<FeedbackState> emit,
  ) async {
    try {
      await getFeedbackCategoriesUseCase();
    } catch (_) {
      // Fail silently for preloading, as it will be retried on screen entry if needed
    }
  }

  Future<void> _onCheckStatus(
    CheckFeedbackStatusEvent event,
    Emitter<FeedbackState> emit,
  ) async {
    emit(const FeedbackLoading());
    try {
      final categories = await getFeedbackCategoriesUseCase();
      emit(FeedbackFormReady(categories: categories));
    } catch (e) {
      emit(FeedbackError(
        message: e.toString().replaceAll('Exception: ', ''),
        categories: const <FeedbackCategory>[],
      ));
    }
  }

  Future<void> _onSubmitFeedback(
    SubmitFeedbackEvent event,
    Emitter<FeedbackState> emit,
  ) async {
    final currentCategories = (state is FeedbackFormReady)
        ? (state as FeedbackFormReady).categories
        : (state is FeedbackError)
            ? (state as FeedbackError).categories
            : const <FeedbackCategory>[];

    emit(const FeedbackLoading());
    try {
      final result = await submitFeedbackUseCase(
        subject: event.subject,
        category: event.category,
        question: event.question,
        media: event.media,
      );

      final successMsg = result['message'] ?? 'Thank you for your feedback. Our team will review it and get back to you soon.';
      emit(FeedbackSubmittedSuccess(message: successMsg));
    } catch (e) {
      emit(FeedbackError(
        message: e.toString().replaceAll('Exception: ', ''),
        categories: currentCategories,
      ));
    }
  }
}
