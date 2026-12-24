import 'package:equatable/equatable.dart';

/// One food or drink a guest can pick.
class GroupMeetingChoice extends Equatable {
  final String key;
  final String label;

  const GroupMeetingChoice({required this.key, required this.label});

  @override
  List<Object?> get props => [key, label];
}

/// Breakfast, lunch, high tea or dinner, and what to ask each guest.
/// The list comes from the server, where admins control it.
class GroupMeetingType extends Equatable {
  final String key;
  final String label;
  final String question;

  /// Empty when guests are not asked anything.
  final List<GroupMeetingChoice> options;

  const GroupMeetingType({
    required this.key,
    required this.label,
    this.question = '',
    this.options = const [],
  });

  @override
  List<Object?> get props => [key, label, question, options];
}

/// How many people chose something, for the host to order.
class GroupMeetingChoiceCount extends Equatable {
  final String label;
  final int count;

  const GroupMeetingChoiceCount({required this.label, required this.count});

  @override
  List<Object?> get props => [label, count];
}
