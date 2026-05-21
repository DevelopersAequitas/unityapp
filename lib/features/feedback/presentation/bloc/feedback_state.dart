import 'package:unity/features/feedback/domain/entities/feedback_category.dart';

abstract class FeedbackState {
  const FeedbackState();
}

class FeedbackInitial extends FeedbackState {
  const FeedbackInitial();
}

class FeedbackLoading extends FeedbackState {
  const FeedbackLoading();
}

class FeedbackFormReady extends FeedbackState {
  final List<FeedbackCategory> categories;

  const FeedbackFormReady({required this.categories});
}

class FeedbackSubmittedSuccess extends FeedbackState {
  final String message;

  const FeedbackSubmittedSuccess({required this.message});
}

class FeedbackError extends FeedbackState {
  final String message;
  final List<FeedbackCategory> categories;

  const FeedbackError({required this.message, required this.categories});
}
