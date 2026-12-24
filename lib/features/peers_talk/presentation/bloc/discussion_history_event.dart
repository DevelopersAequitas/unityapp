import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';

sealed class DiscussionHistoryEvent extends Equatable {
  const DiscussionHistoryEvent();
  @override
  List<Object?> get props => [];
}

final class DiscussionHistoryPageRequested extends DiscussionHistoryEvent {
  const DiscussionHistoryPageRequested(this.page);
  final int page;
  @override
  List<Object?> get props => [page];
}

final class HistoryAttendeeRequested extends DiscussionHistoryEvent {
  const HistoryAttendeeRequested(this.attendee);
  final PeerEntity attendee;
  @override
  List<Object?> get props => [attendee];
}
