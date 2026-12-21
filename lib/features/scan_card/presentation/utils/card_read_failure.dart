import 'package:dio/dio.dart';

/// Why PG Genie could not read a card, in words the member can act on.
enum CardReadFailure {
  noConnection(
    'No connection',
    'Check your internet connection and try again.',
  ),
  slow(
    'It took too long',
    'PG Genie is slow right now. Try again in a moment.',
  ),
  busy(
    'PG Genie is busy',
    'Too many people are scanning. Try again in a minute.',
  ),
  signIn(
    'Please sign in again',
    'Your session has ended. Sign in and try again.',
  ),
  unavailable(
    'Card reading is not available yet',
    'This feature is being set up. You can type the details in for now.',
  ),
  other(
    'PG Genie could not read the card',
    'Try again, or type the details in.',
  );

  final String title;
  final String help;

  const CardReadFailure(this.title, this.help);

  /// Works out the reason from what went wrong. The photo is not the problem
  /// in any of these, so it is kept for another try.
  static CardReadFailure from(Object error) {
    if (error is! DioException) return other;
    switch (error.type) {
      case DioExceptionType.connectionError:
        return noConnection;
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return slow;
      default:
        break;
    }
    return switch (error.response?.statusCode) {
      401 || 403 => signIn,
      404 || 405 => unavailable,
      429 => busy,
      500 || 502 || 503 || 504 => busy,
      _ => other,
    };
  }
}
