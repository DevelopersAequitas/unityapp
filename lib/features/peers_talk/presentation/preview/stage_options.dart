part of '../peers_talk.dart';

extension _StageOptions on _StageState {
  Future<void> options() async {
    final action = await menu('Discussion options', [
      'Share preview',
      'Report discussion',
      if (joined) ...[
        if (kDebugMode) 'Switch preview role',
        if (kDebugMode && m.manages) 'Simulate hand request',
        if (m.role == _Role.host) 'End discussion',
      ],
    ]);
    if (action == null || !mounted) return;
    if (action == 'Switch preview role') {
      final choice = await menu('Simulate a role', [
        for (final role in _Role.values) role.name,
      ]);
      if (choice != null && mounted) {
        change(() {
          m.role = _Role.values.byName(choice);
          m.mic = false;
          r.hands.remove(_me);
        });
      }
    } else if (action == 'Simulate hand request') {
      final ids = participants.where(
        (i) => i != _me && !r.stage.contains(i) && !r.hands.contains(i),
      );
      if (ids.isEmpty) {
        _notice(context, 'No eligible listeners in this discussion.');
        return;
      }
      change(() => r.hands.add(ids.first));
    } else if (action == 'End discussion') {
      if (await menu('End this session for everyone?', [
                'End preview session',
                'Cancel',
              ]) ==
              'End preview session' &&
          mounted) {
        r.ended = !r.global;
        r.hands.clear();
        r.messages.clear();
        r.reaction = '';
        exit();
      }
    } else if (action == 'Share preview') {
      await discussionSheet<void>(
        context: context,
        builder: (c) => ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            const Text('Share preview'),
            SelectableText(
              'Group Discussion · ${r.name}\n${r.topic}\n${r.scope}',
            ),
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } else {
      done('Discussion report saved in preview activity');
    }
  }
}
