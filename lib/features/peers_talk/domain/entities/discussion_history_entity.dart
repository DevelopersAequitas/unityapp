import 'package:equatable/equatable.dart';
import '../../../peers/domain/entities/peer_entity.dart';

class DiscussionRecordEntity extends Equatable {
  const DiscussionRecordEntity({
    required this.name,
    this.attendees = const [],
    this.attendeeCount,
    this.startedAt,
    this.duration,
  });

  final String name;

  /// Only filled for discussions the user created.
  final List<PeerEntity> attendees;
  final int? attendeeCount;
  final DateTime? startedAt;
  final Duration? duration;

  @override
  List<Object?> get props => [
    name,
    attendees,
    attendeeCount,
    startedAt,
    duration,
  ];
}

class DiscussionHistoryPageEntity extends Equatable {
  const DiscussionHistoryPageEntity({required this.records, this.lastPage = 1});
  final List<DiscussionRecordEntity> records;
  final int lastPage;
  @override
  List<Object?> get props => [records, lastPage];
}
