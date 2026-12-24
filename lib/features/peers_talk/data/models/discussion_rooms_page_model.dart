import '../../domain/entities/discussion_rooms_page_entity.dart';
import '../../talk_api.dart';
import 'discussion_room_model.dart';

class DiscussionRoomsPageModel {
  const DiscussionRoomsPageModel({
    required this.rooms,
    this.hosted,
    this.global,
    this.nextCursor,
    this.isIndustryKnown = false,
    this.industry,
  });
  final List<DiscussionRoomModel> rooms;
  final List<DiscussionRoomModel>? hosted;
  final DiscussionRoomModel? global;
  final String? nextCursor;
  final bool isIndustryKnown;
  final Json? industry;

  /// [highlights] is null for every page after the first.
  factory DiscussionRoomsPageModel.fromJson(
    Json list, {
    required bool mine,
    Json? highlights,
  }) {
    final industrySource = highlights == null
        ? null
        : [list, highlights]
              .where((json) => json.containsKey('current_user_industry'))
              .firstOrNull;
    final industry = industrySource?['current_user_industry'];
    final global = highlights?['global_room'] ?? list['global_room'];
    final models = rows(
      list[mine ? 'hosted' : 'items'],
    ).map(DiscussionRoomModel.fromJson).toList(growable: false);
    return DiscussionRoomsPageModel(
      rooms: models,
      hosted: mine ? models : null,
      global: highlights == null
          ? null
          : global is Json
          ? DiscussionRoomModel.fromJson(global)
          : DiscussionRoomModel.globalFallback,
      nextCursor: list['next_cursor'] as String?,
      isIndustryKnown: industrySource != null,
      industry: industry is Json ? industry : null,
    );
  }

  DiscussionRoomsPageEntity toEntity({String mineSearch = ''}) {
    final query = mineSearch.toLowerCase();
    final entities = rooms.map((room) => room.toEntity());
    return DiscussionRoomsPageEntity(
      rooms: hosted == null
          ? entities.toList(growable: false)
          : entities
                .where(
                  (room) =>
                      const {'live', 'scheduled'}.contains(room.status) &&
                      '${room.name} ${room.topic}'.toLowerCase().contains(
                        query,
                      ),
                )
                .toList(growable: false),
      global: global?.toEntity(),
      nextCursor: nextCursor,
      hostedIds: hosted?.map((room) => room.id).toSet(),
      isIndustryKnown: isIndustryKnown,
      industry: industry == null
          ? null
          : DiscussionIndustryEntity(
              id: industry!['id']?.toString(),
              name: industry!['name']?.toString(),
            ),
    );
  }
}
