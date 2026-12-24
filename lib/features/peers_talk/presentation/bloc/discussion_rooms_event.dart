import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_rooms_page_entity.dart';

sealed class DiscussionRoomsEvent extends Equatable {
  const DiscussionRoomsEvent();
  @override
  List<Object?> get props => [];
}

final class DiscussionRoomsStarted extends DiscussionRoomsEvent {
  const DiscussionRoomsStarted({
    this.linkedRoomId,
    this.chapterId,
    this.profileIndustryId,
  });
  final String? linkedRoomId, chapterId, profileIndustryId;
  @override
  List<Object?> get props => [linkedRoomId, chapterId, profileIndustryId];
}

final class DiscussionRoomsRequested extends DiscussionRoomsEvent {
  const DiscussionRoomsRequested({this.more = false});
  final bool more;
  @override
  List<Object?> get props => [more];
}

final class DiscussionRoomsFilterSelected extends DiscussionRoomsEvent {
  const DiscussionRoomsFilterSelected(this.filter);
  final DiscussionRoomFilter filter;
  @override
  List<Object?> get props => [filter];
}

final class DiscussionRoomsSearchChanged extends DiscussionRoomsEvent {
  const DiscussionRoomsSearchChanged(this.search);
  final String search;
  @override
  List<Object?> get props => [search];
}

/// Shows a discussion the user has just created.
final class DiscussionRoomsRoomCreated extends DiscussionRoomsEvent {
  const DiscussionRoomsRoomCreated(this.roomId, {required this.scheduled});
  final String roomId;
  final bool scheduled;
  @override
  List<Object?> get props => [roomId, scheduled];
}

/// Loads what the create form needs before it opens.
final class DiscussionRoomsFormRequested extends DiscussionRoomsEvent {
  const DiscussionRoomsFormRequested();
}
