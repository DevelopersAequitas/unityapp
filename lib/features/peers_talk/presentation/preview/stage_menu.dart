part of '../peers_talk.dart';

extension _StageMenu on _StageState {
  Future<String?> menu(String title, List<String> options, {int? peer}) =>
      discussionSheet<String>(
        context: context,
        builder: (c) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (peer == null)
                ListTile(
                  title: Text(title, style: Theme.of(c).textTheme.titleLarge),
                )
              else ...[
                ListTile(
                  leading: _Face(peer, size: 48),
                  title: Text(
                    _people[peer].$1,
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                  subtitle: Text('${_people[peer].$2} • ${_people[peer].$3}'),
                ),
                const Divider(),
              ],
              for (final item in options)
                ListTile(
                  leading: peer == null
                      ? null
                      : Icon(switch (item) {
                          'Connect' => Icons.person_add_alt,
                          'Request meeting' => Icons.calendar_month_outlined,
                          'Give referral' => Icons.handshake_outlined,
                          'Report peer' => Icons.flag_outlined,
                          'Block peer' => Icons.block,
                          'Approve hand' => Icons.check_circle_outline,
                          'Decline hand' => Icons.cancel_outlined,
                          'Make moderator' => Icons.shield_outlined,
                          'Mute speaker' => Icons.mic_off_outlined,
                          _ => Icons.chevron_right,
                        }),
                  title: Text(item),
                  onTap: () => Navigator.pop(c, item),
                ),
            ],
          ),
        ),
      );

  Iterable<int> get participants => [
    for (int i = 0; i < _me; i++)
      if ((!r.mine || r.invited.contains(i) || r.stage.contains(i)) &&
          !r.removed.contains(i) &&
          !m.blocked.contains(i))
        i,
    if (joined || r.mine) _me,
  ];
  _Role role(int i) {
    if (i == _me) return joined ? m.role : _Role.host;
    if (joined && m.role == _Role.host && i == r.host) return _Role.moderator;
    return r.role(i);
  }
}
