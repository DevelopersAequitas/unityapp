import '../../domain/entities/discussion_draft_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../talk_api.dart';

class DiscussionDraftModel {
  const DiscussionDraftModel(this._draft);
  final DiscussionDraftEntity _draft;

  Json get _shared => {
    'name': _draft.name,
    'topic': _draft.topic,
    'allow_chat': _draft.allowChat,
    'allow_raised_hands': _draft.allowRaisedHands,
  };
  String? get _startsAt => _draft.startsAt?.toUtc().toIso8601String();

  Json toCreateJson() => {
    ..._shared,
    if (_draft.industryId != null) 'industry_category_id': _draft.industryId,
    if (_draft.durationMinutes != null)
      'duration_minutes': _draft.durationMinutes,
    'preassigned_speaker_ids': _draft.speakerIds,
    'preassigned_moderator_ids': _draft.moderatorIds,
    'scope': _draft.scope,
    if (_draft.isScheduled) 'starts_at': _startsAt,
  };

  /// Timing cannot change once [room] is live.
  Json toUpdateJson(DiscussionRoomEntity room) => {
    ..._shared,
    'industry_category_id': _draft.industryId,
    if (!room.isLive) ...{
      if (_draft.durationMinutes != null || room.durationMinutes != null)
        'duration_minutes': _draft.durationMinutes,
      if (room.hasEndTime &&
          (_draft.durationMinutes != room.durationMinutes ||
              _draft.startsAt != room.startsAt))
        'ends_at': null,
      'starts_at': _startsAt,
    },
  };
}
