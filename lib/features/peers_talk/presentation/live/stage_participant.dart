part of '../live_rooms.dart';

extension _StageParticipant on _LiveStageState {
  Future<void> participant(Json p) async {
    final user = p['user'] as Json;
    final id = segment(p['user_id']);
    final own = p['user_id'] == t.snapshot['my_participant']?['user_id'];
    final host = t.isHost;
    final manage =
        !own &&
        t.manages &&
        p['role'] != 'host' &&
        (host || p['role'] != 'moderator');
    final action = await discussionSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: _Avatar(user),
              title: Text(user['display_name'].toString()),
              subtitle: Text(
                [
                  user['designation'],
                  user['company_name'],
                ].whereType<String>().join(' · '),
              ),
            ),
            for (final entry in <String, String>{
              'profile': 'View business profile',
              if (manage) ...{
                if (p['role'] == 'listener' &&
                    p['can_publish_audio'] != true) ...{
                  if (!t.handRaised(p)) 'invite': 'Invite to speak',
                } else ...{
                  'mute': 'Mute speaker',
                  'demote': 'Move to audience',
                },
                if (host) ...{
                  if (!t.globalRoom)
                    if (p['role'] == 'moderator')
                      'revoke_moderator': 'Remove moderator role'
                    else
                      'grant_moderator': 'Make moderator',
                  'transfer_host': 'Transfer hosting',
                },
                'remove': 'Remove from GD',
                'ban': 'Ban from GD',
              },
            }.entries)
              ListTile(
                title: Text(entry.value),
                onTap: () => Navigator.pop(c, entry.key),
              ),
          ],
        ),
      ),
    );
    if (!mounted || session != t.session || action == null) return;
    if (action == 'profile') {
      await Navigator.pushNamed(context, '/peer-profile', arguments: id);
      return;
    }
    if (action == 'invite') {
      await t.act(ApiEndpoints.peersTalkSpeakerInvites, body: {'user_id': id});
      return;
    }
    if (await confirmDiscussion(
          context,
          '${action.replaceAll('_', ' ')} · ${user['display_name']}?',
        ) &&
        mounted &&
        session == t.session) {
      await t.act(ApiEndpoints.peersTalkParticipantAction(id, action));
    }
  }
}
