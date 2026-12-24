import 'package:equatable/equatable.dart';

/// The discussion the user is currently in, if any.
class ActiveDiscussionEntity extends Equatable {
  const ActiveDiscussionEntity({this.roomId, this.isChanging = false});
  final String? roomId;

  /// Joining or leaving right now.
  final bool isChanging;
  bool get isBusy => roomId != null || isChanging;
  @override
  List<Object?> get props => [roomId, isChanging];
}

class DiscussionInvitesEntity extends Equatable {
  const DiscussionInvitesEntity({required this.confirmed, this.sent});

  /// Null when the server did not say.
  final int? sent;
  final Set<String> confirmed;
  @override
  List<Object?> get props => [sent, confirmed];
}

/// Whether the user can add Peers to the live discussion right now.
class DiscussionInviteAccessEntity extends Equatable {
  const DiscussionInviteAccessEntity({
    this.canInvite = true,
    this.excludedIds = const {},
  });
  final bool canInvite;

  /// Peers who are already in or already invited.
  final Set<String> excludedIds;
  @override
  List<Object?> get props => [canInvite, excludedIds];
}
