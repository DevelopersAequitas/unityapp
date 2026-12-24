import 'package:equatable/equatable.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../domain/entities/discussion_rooms_page_entity.dart';
import 'discussion_rooms_signal.dart';

enum DiscussionRoomsStatus { initial, loading, success, error }

class DiscussionRoomsState extends Equatable {
  const DiscussionRoomsState({
    this.status = DiscussionRoomsStatus.initial,
    this.filter = DiscussionRoomFilter.all,
    this.search = '',
    this.rooms = const [],
    this.global,
    this.cursor,
    this.error,
    this.hostedIds = const {},
    this.industries = const {},
    this.isIndustryKnown = false,
    this.industry,
    this.isPreparingForm = false,
    this.signal,
  });

  final DiscussionRoomsStatus status;
  final DiscussionRoomFilter filter;
  final String search;
  final List<DiscussionRoomEntity> rooms;
  final DiscussionRoomEntity? global;
  final String? cursor, error;
  final Set<String> hostedIds;
  final Map<String, String> industries;
  final bool isIndustryKnown, isPreparingForm;
  final DiscussionIndustryEntity? industry;
  final DiscussionRoomsSignal? signal;

  bool get isLoading =>
      status == DiscussionRoomsStatus.initial ||
      status == DiscussionRoomsStatus.loading;

  /// [cursor], [error] and [signal] take a getter so they can be cleared.
  DiscussionRoomsState copyWith({
    DiscussionRoomsStatus? status,
    DiscussionRoomFilter? filter,
    String? search,
    List<DiscussionRoomEntity>? rooms,
    DiscussionRoomEntity? global,
    String? Function()? cursor,
    String? Function()? error,
    Set<String>? hostedIds,
    Map<String, String>? industries,
    bool? isIndustryKnown,
    DiscussionIndustryEntity? Function()? industry,
    bool? isPreparingForm,
    DiscussionRoomsSignal? signal,
  }) => DiscussionRoomsState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    search: search ?? this.search,
    rooms: rooms ?? this.rooms,
    global: global ?? this.global,
    cursor: cursor == null ? this.cursor : cursor(),
    error: error == null ? this.error : error(),
    hostedIds: hostedIds ?? this.hostedIds,
    industries: industries ?? this.industries,
    isIndustryKnown: isIndustryKnown ?? this.isIndustryKnown,
    industry: industry == null ? this.industry : industry(),
    isPreparingForm: isPreparingForm ?? this.isPreparingForm,
    signal: signal,
  );

  @override
  List<Object?> get props => [
    status, filter, search, rooms, global, cursor, error, hostedIds, //
    industries, isIndustryKnown, industry, isPreparingForm, signal,
  ];
}
