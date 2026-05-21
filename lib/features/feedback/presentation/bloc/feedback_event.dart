abstract class FeedbackEvent {
  const FeedbackEvent();
}

class PreloadFeedbackCategoriesEvent extends FeedbackEvent {
  const PreloadFeedbackCategoriesEvent();
}

class CheckFeedbackStatusEvent extends FeedbackEvent {
  const CheckFeedbackStatusEvent();
}

class SubmitFeedbackEvent extends FeedbackEvent {
  final String subject;
  final String category;
  final String question;
  final List<String>? media;

  const SubmitFeedbackEvent({
    required this.subject,
    required this.category,
    required this.question,
    this.media,
  });
}
