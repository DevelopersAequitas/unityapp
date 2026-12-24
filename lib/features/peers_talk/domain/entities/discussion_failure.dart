/// An error whose [message] is safe to show to the user.
class DiscussionFailure implements Exception {
  const DiscussionFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

String discussionErrorMessage(Object error) =>
    error is DiscussionFailure ? error.message : 'That didn’t work. Try again.';
