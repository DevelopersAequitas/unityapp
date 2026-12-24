import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';

sealed class DiscussionActionEvent extends Equatable {
  const DiscussionActionEvent();
  @override
  List<Object?> get props => [];
}

final class DiscussionDetailsRequested extends DiscussionActionEvent {
  const DiscussionDetailsRequested(this.roomId);
  final String roomId;
  @override
  List<Object?> get props => [roomId];
}

final class GlobalDiscussionJoinRequested extends DiscussionActionEvent {
  const GlobalDiscussionJoinRequested(this.room);
  final DiscussionRoomEntity room;
  @override
  List<Object?> get props => [room];
}

final class DiscussionEnterRequested extends DiscussionActionEvent {
  const DiscussionEnterRequested(this.roomId, {required this.start});
  final String roomId;
  final bool start;
  @override
  List<Object?> get props => [roomId, start];
}

final class DiscussionReminderToggled extends DiscussionActionEvent {
  const DiscussionReminderToggled(this.room);
  final DiscussionRoomEntity room;
  @override
  List<Object?> get props => [room];
}

final class DiscussionCancelRequested extends DiscussionActionEvent {
  const DiscussionCancelRequested(this.roomId);
  final String roomId;
  @override
  List<Object?> get props => [roomId];
}

final class DiscussionUpdateSubmitted extends DiscussionActionEvent {
  const DiscussionUpdateSubmitted(this.room, this.draft);
  final DiscussionRoomEntity room;
  final DiscussionDraftEntity draft;
  @override
  List<Object?> get props => [room, draft];
}
