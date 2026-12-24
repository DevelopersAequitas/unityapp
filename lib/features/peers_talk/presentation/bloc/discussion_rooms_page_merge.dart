import '../../domain/entities/discussion_rooms_page_entity.dart';
import 'discussion_rooms_state.dart';

extension DiscussionRoomsPageMerge on DiscussionRoomsState {
  String get missingIndustryMessage => isIndustryKnown
      ? 'Your industry isn’t linked to GDs yet.'
      : 'We couldn’t load your industry. Refresh and try again.';

  DiscussionRoomsState startLoading({required bool more}) => copyWith(
    status: DiscussionRoomsStatus.loading,
    error: () => null,
    rooms: more ? null : const [],
    cursor: more ? null : () => null,
  );

  DiscussionRoomsState withCreated(String roomId, {required bool scheduled}) =>
      copyWith(
        hostedIds: {...hostedIds, roomId},
        filter: scheduled
            ? DiscussionRoomFilter.upcoming
            : DiscussionRoomFilter.all,
      );

  /// Adds [page] below the rooms already shown, without repeating any.
  DiscussionRoomsState withPage(DiscussionRoomsPageEntity page) {
    final pinned = page.global ?? global;
    final seen = {?pinned?.id, for (final room in rooms) room.id};
    return copyWith(
      status: DiscussionRoomsStatus.success,
      global: pinned,
      rooms: [
        ...rooms,
        for (final room in page.rooms)
          if (!room.isGlobal && seen.add(room.id)) room,
      ],
      cursor: () => page.nextCursor,
      hostedIds: page.hostedIds,
      isIndustryKnown: page.isIndustryKnown ? true : null,
      industry: page.isIndustryKnown ? () => page.industry : null,
    );
  }
}
