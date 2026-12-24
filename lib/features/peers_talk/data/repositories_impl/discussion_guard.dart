import '../../domain/entities/discussion_failure.dart';
import '../../talk_api.dart';

/// Turns transport errors into failures the domain layer understands.
Future<T> guardDiscussion<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on TalkError catch (error) {
    throw DiscussionFailure(error.message);
  }
}
