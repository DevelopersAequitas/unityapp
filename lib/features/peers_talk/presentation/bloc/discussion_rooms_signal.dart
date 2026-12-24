import 'package:equatable/equatable.dart';

/// Something the screen should do once.
sealed class DiscussionRoomsSignal extends Equatable {
  const DiscussionRoomsSignal();
  @override
  List<Object?> get props => [];
}

final class DiscussionRoomsNotice extends DiscussionRoomsSignal {
  const DiscussionRoomsNotice(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}

final class DiscussionRoomsLinkReady extends DiscussionRoomsSignal {
  const DiscussionRoomsLinkReady(this.roomId);
  final String roomId;
  @override
  List<Object?> get props => [roomId];
}

final class DiscussionRoomsFormReady extends DiscussionRoomsSignal {
  const DiscussionRoomsFormReady();
}
