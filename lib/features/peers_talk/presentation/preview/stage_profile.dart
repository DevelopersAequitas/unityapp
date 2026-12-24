part of '../peers_talk.dart';

extension _StageProfile on _StageState {
  Future<void> profile(int i) async {
    if (i == _me) return;
    final p = _people[i];
    final manage =
        joined &&
        m.manages &&
        i != r.host &&
        (m.role == _Role.host || !r.moderators.contains(i));
    final action = await menu('${p.$1} · ${p.$2}\n${p.$3}', [
      if (manage) ...[
        if (r.hands.contains(i) && m.role == _Role.host) ...[
          'Approve hand',
          'Decline hand',
        ] else if (!r.stage.contains(i) && !r.hands.contains(i))
          'Invite to stage',
        if (r.stage.contains(i)) ...['Mute speaker', 'Move to audience'],
        if (m.role == _Role.host && !r.moderators.contains(i)) 'Make moderator',
        'Remove from discussion',
      ],
      m.connections.contains(i) ? 'Cancel connection request' : 'Connect',
      'Request meeting',
      'Give referral',
      'Report peer',
      'Block peer',
    ], peer: i);
    if (action == null || !mounted) return;
    change(() {
      switch (action) {
        case 'Approve hand':
          r.hands.remove(i);
          r.muted.add(i);
        case 'Invite to stage':
          r.stage.add(i);
          r.hands.remove(i);
          r.muted.add(i);
        case 'Decline hand':
          r.hands.remove(i);
        case 'Mute speaker':
          r.muted.add(i);
        case 'Move to audience':
          r.stage.remove(i);
          r.moderators.remove(i);
        case 'Make moderator':
          r.stage.add(i);
          r.moderators.add(i);
          r.hands.remove(i);
        case 'Remove from discussion':
          r.removed.add(i);
          r.hands.remove(i);
        case 'Connect':
          m.connections.add(i);
        case 'Cancel connection request':
          m.connections.remove(i);
        case 'Block peer':
          m.blocked.add(i);
          r.hands.remove(i);
      }
    });
    done('Preview · $action · ${p.$1}');
  }
}
