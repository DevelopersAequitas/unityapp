import '../../domain/entities/discussion_room_entity.dart';
import '../../talk_api.dart';

class DiscussionRoomModel {
  const DiscussionRoomModel(this._json);
  factory DiscussionRoomModel.fromJson(Json json) => DiscussionRoomModel(json);
  final Json _json;

  /// Shown until the server returns the shared room.
  static const globalFallback = DiscussionRoomModel({
    'id': 'room_global',
    'name': 'Global Room',
    'topic': 'Open to all Peers',
    'scope': 'public',
    'status': 'idle',
    'is_global': true,
  });

  String get id => _json['id']?.toString() ?? '';
  String get status => _text('status') ?? '';
  String? _text(String key) => _json[key]?.toString();

  DiscussionRoomEntity toEntity() {
    final actions = _json['allowed_actions'];
    final host = _json['host'];
    return DiscussionRoomEntity(
      id: id,
      name: _text('name') ?? 'Group Discussion',
      topic: _text('topic') ?? '',
      scope: _text('scope') ?? '',
      status: status,
      isGlobal: _json['is_global'] == true || id == 'room_global',
      sessionId: _text('session_id')?.trim() ?? '',
      startsAt: DateTime.tryParse(_text('starts_at') ?? '')?.toLocal(),
      hasEndTime: _json['ends_at'] != null,
      durationMinutes: int.tryParse(_text('duration_minutes') ?? ''),
      industryId: _text('industry_category_id'),
      allowChat: _json['allow_chat'] != false,
      allowRaisedHands: _json['allow_raised_hands'] != false,
      hasReminder: _json['has_reminder'] == true,
      allowedActions: actions is List
          ? actions.whereType<String>().toSet()
          : const {},
      host: host is Json ? _host(host) : null,
      peopleCount:
          (int.tryParse(_text('speaker_count') ?? '') ?? 0) +
          (int.tryParse(_text('listener_count') ?? '') ?? 0),
    );
  }

  static DiscussionHostEntity _host(Json host) => DiscussionHostEntity(
    name: (host['display_name'] ?? host['name'] ?? 'Host').toString(),
    photoUrl: host['profile_photo_url']?.toString(),
  );
}
