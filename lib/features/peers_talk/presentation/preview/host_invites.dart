part of '../peers_talk.dart';

extension _HostInvites on _HostState {
  Widget hostInvites() => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text('Invite peers · ${roles.length}'),
    subtitle: const Text('Choose listeners, speakers and moderators'),
    children: [
      for (int i = 0; i < _me; i++)
        DiscussionChoice(
          leading: _Face(i, size: 32),
          title: _people[i].$1,
          value: roles[i] ?? 'Skip',
          options: {
            for (final role in ['Skip', 'Listener', 'Speaker', 'Moderator'])
              role: role,
          },
          onChanged: (v) => refreshView(() {
            if (v == 'Skip') {
              roles.remove(i);
            } else {
              roles[i] = v;
            }
          }),
        ),
    ],
  );
}
