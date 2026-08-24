import '../../domain/entities/mentor_submission.dart';

abstract class MentorEvent {
  const MentorEvent();
}

class FetchMentorSubmissionsEvent extends MentorEvent {
  const FetchMentorSubmissionsEvent();
}

class SubmitMentorApplicationEvent extends MentorEvent {
  final MentorSubmission submission;

  const SubmitMentorApplicationEvent(this.submission);
}

class ResetMentorFormEvent extends MentorEvent {
  const ResetMentorFormEvent();
}
