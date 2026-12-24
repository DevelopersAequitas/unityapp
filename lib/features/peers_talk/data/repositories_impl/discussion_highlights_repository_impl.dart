import '../../../../core/constants/api_endpoints.dart';
import '../../domain/entities/discussion_highlights_entity.dart';
import '../../domain/entities/discussion_room_entity.dart';
import '../../domain/repositories/discussion_highlights_repository.dart';
import '../../talk_api.dart';
import '../../talk_session.dart';
import '../datasources/discussion_rooms_data_source.dart';
import '../models/discussion_room_model.dart';
import 'discussion_guard.dart';

class DiscussionHighlightsRepositoryImpl
    implements DiscussionHighlightsRepository {
  const DiscussionHighlightsRepositoryImpl(this._session, this._rooms);
  final TalkSession _session;

  /// Remembers each room, so it can be entered from Home.
  final DiscussionRoomsDataSource _rooms;

  @override
  Future<DiscussionHighlightsEntity> getHighlights() => guardDiscussion(
    () async {
      final json = await _session.api.request(ApiEndpoints.peersTalkHighlights);
      _session.applyInviteRules(json['invite_rules']);
      return DiscussionHighlightsEntity(
        live: rows(json['featured_rooms']).map(_room).nonNulls.toList(),
        next: _room(json['next_scheduled_room']),
        openMic: _room(json['global_room']),
      );
    },
  );

  DiscussionRoomEntity? _room(Object? json) {
    if (json is! Json) return null;
    _rooms.remember(json);
    return DiscussionRoomModel.fromJson(json).toEntity();
  }
}
