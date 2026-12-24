import 'package:flutter/foundation.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../talk_api.dart';
import '../../talk_session.dart';
import '../models/discussion_room_model.dart';
import '../models/discussion_rooms_page_model.dart';

/// Keeps the raw rooms it has seen, because [TalkSession] needs the full
/// response when the user enters one.
class DiscussionRoomsDataSource {
  DiscussionRoomsDataSource(this._session);
  final TalkSession _session;
  final _rooms = <String, Json>{};
  TalkApi get _api => _session.api;

  Json room(String id) =>
      _rooms[id] ?? (throw const TalkError('This GD isn’t available.'));

  void remember(Json room) {
    final id = room['id']?.toString();
    if (id != null) _rooms[id] = room;
  }

  Future<DiscussionRoomsPageModel> getRooms({
    required bool mine,
    String search = '',
    String? cursor,
    String? industryId,
    String? status,
    String? scope,
    String? scopeId,
  }) async {
    final [list, highlights] = await Future.wait<Json?>([
      mine
          ? _api.request(ApiEndpoints.peersTalkMyRooms)
          : _api.rooms(
              industry: industryId,
              search: search,
              cursor: cursor,
              status: status,
              scope: scope,
              scopeId: scopeId,
            ),
      if (cursor == null) _highlights() else Future<Json?>.value(),
    ]);
    _session.applyInviteRules(highlights?['invite_rules']);
    final global = highlights?['global_room'] ?? list!['global_room'];
    [
      ...rows(list!['hosted']),
      ...rows(list['items']),
      if (global is Json) global,
    ].forEach(remember);
    return DiscussionRoomsPageModel.fromJson(
      list,
      mine: mine,
      highlights: highlights,
    );
  }

  /// Room discovery should survive an unavailable Highlights API.
  Future<Json> _highlights() async {
    try {
      return await _api.request(ApiEndpoints.peersTalkHighlights);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[Group Discussion] Highlights unavailable: $error');
      }
      return {};
    }
  }

  Future<DiscussionRoomModel> getRoom(String id) async {
    final json = await _api.details(id);
    segment(json['id']);
    final known = _rooms[id]?['status'];
    remember(json);
    return DiscussionRoomModel.fromJson({
      ...json,
      'status': json['status'] ?? known,
    });
  }

  Future<void> setReminder(String id, {required bool enabled}) =>
      _api.setReminder(id, enabled);

  Future<void> cancel(String id) =>
      _api.post(ApiEndpoints.peersTalkRoomCancel(id));

  Future<void> update(String id, Json changes) => _api.request(
    ApiEndpoints.peersTalkRoom(id),
    method: 'PATCH',
    body: changes,
  );

  Future<String> create(Json draft) async {
    final result = await _api.post(ApiEndpoints.peersTalkRooms, draft);
    remember({...draft, ...result});
    return result['id'].toString();
  }

  Future<Json> invite(String id, List<String> peerIds) => _api.post(
    ApiEndpoints.peersTalkRoomInvitations(segment(id)),
    {'user_ids': peerIds},
  );
}
