import 'package:equatable/equatable.dart';
import 'discussion_room_entity.dart';

enum DiscussionRoomFilter {
  all,
  live,
  upcoming,
  mine,
  industry,
  circles,
  chapter,
}

class DiscussionIndustryEntity extends Equatable {
  const DiscussionIndustryEntity({this.id, this.name});
  final String? id, name;
  @override
  List<Object?> get props => [id, name];
}

class DiscussionRoomsPageEntity extends Equatable {
  const DiscussionRoomsPageEntity({
    required this.rooms,
    this.global,
    this.nextCursor,
    this.hostedIds,
    this.isIndustryKnown = false,
    this.industry,
  });

  final List<DiscussionRoomEntity> rooms;

  /// Only returned with the first page.
  final DiscussionRoomEntity? global;
  final String? nextCursor;

  /// Only returned for the user's own discussions.
  final Set<String>? hostedIds;

  /// True when the server answered, even if the user has no industry.
  final bool isIndustryKnown;
  final DiscussionIndustryEntity? industry;

  @override
  List<Object?> get props => [
    rooms,
    global,
    nextCursor,
    hostedIds,
    isIndustryKnown,
    industry,
  ];
}
