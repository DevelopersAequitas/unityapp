import 'package:equatable/equatable.dart';
import 'discussion_room_entity.dart';

/// What is on now and next, for the card on Home.
class DiscussionHighlightsEntity extends Equatable {
  const DiscussionHighlightsEntity({
    this.live = const [],
    this.next,
    this.openMic,
  });

  final List<DiscussionRoomEntity> live;
  final DiscussionRoomEntity? next;

  /// Null when admins have turned it off.
  final DiscussionRoomEntity? openMic;

  /// The one discussion worth showing: a live one, then one that starts within
  /// a day, then Open Mic if it can be joined, then whatever is left.
  DiscussionRoomEntity? best(DateTime now) {
    final joinable = live.where((room) => room.can('join')).firstOrNull;
    final startsAt = next?.startsAt;
    final isSoon =
        startsAt != null && startsAt.difference(now) < const Duration(days: 1);
    return joinable ??
        (isSoon ? next : null) ??
        (openMic?.isOpen == true ? openMic : null) ??
        next ??
        openMic;
  }

  @override
  List<Object?> get props => [live, next, openMic];
}
