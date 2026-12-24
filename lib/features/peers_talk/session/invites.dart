part of '../talk_session.dart';

extension TalkInvites on TalkSession {
  Future<int> messageInvitees(
    Json target, {
    required bool live,
    Iterable<String> guests = const [],
  }) async {
    final roles = <String, String>{
      for (final role in ['speaker', 'moderator'])
        if (target['preassigned_${role}_ids'] is List)
          for (final id
              in (target['preassigned_${role}_ids'] as List)
                  .whereType<String>())
            id: role,
    };
    final ids = target['scope'] == 'private'
        ? guests.toSet()
        : roles.keys.toSet();
    final send = sendInviteMessage;
    final start = DateTime.tryParse(target['starts_at'].toString())?.toUtc();
    if (send == null || (!live && start == null)) return ids.length;
    final when = live
        ? 'It’s live now.'
        : 'Scheduled for ${start!.toIso8601String().substring(0, 16).replaceFirst("T", " ")} UTC.';
    final duration = target['duration_minutes'];
    final epoch = _epoch;
    var failed = 0;
    Future<void> deliver(String id) async {
      if (!valid(epoch)) {
        failed++;
        return;
      }
      final role = roles[id];
      final asRole = role == null ? '' : ' as a $role';
      try {
        await send(
          id,
          'Group Discussion • ${target["name"]}\nHi! I’d love you to join me$asRole. $when${duration == null ? "" : " Duration: $duration min."}\npeersunity://peers-talk/room/${segment(target["id"])}',
        );
      } catch (_) {
        failed++;
      }
    }

    final recipients = ids.toList();
    for (var i = 0; i < recipients.length; i += 4) {
      await Future.wait(recipients.skip(i).take(4).map(deliver));
    }
    return failed;
  }

  bool get canInvitePeers =>
      role == 'host' &&
      room?['scope'] == 'private' &&
      session.isNotEmpty &&
      peerSearch != null &&
      !closing;
  Set<String> get excludedPeers => {
    ...invitedPeers,
    for (final source in [room, snapshot])
      for (final field in ['invited_user_ids', 'active_participant_ids'])
        if (source?[field] is List)
          ...(source![field] as List).whereType<String>(),
    for (final p in [
      snapshot['my_participant'],
      ...rows(snapshot['stage']),
      ...listeners,
    ])
      if (p is Json && p['user_id'] != null) p['user_id'].toString(),
  };
}
