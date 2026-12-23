part of 'peers_talk.dart';

class _Stage extends StatefulWidget {
  const _Stage(this.model, this.room);
  final _Preview model;
  final _Room room;
  @override
  State<_Stage> createState() => _StageState();
}

class _StageState extends State<_Stage> {
  _Preview get m => widget.model;
  _Room get r => widget.room;
  bool get joined => m.active == r;
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(action);
    m.update();
  }

  void done(String message) {
    m.log(message);
    _notice(context, message);
  }

  void exit({bool mini = false}) {
    if (joined) {
      if (mini) {
        m.mini = true;
        m.update();
      } else {
        m.leave();
      }
    }
    Navigator.pop(context);
  }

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
                  leading: _Face(peer, size: 44),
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
                          'Request meeting' => Icons.calendar_month,
                          'Give referral' => Icons.handshake_outlined,
                          'Report peer' => Icons.flag_outlined,
                          'Block peer' => Icons.block,
                          'Approve hand' => Icons.check_circle_outline,
                          'Decline hand' => Icons.cancel_outlined,
                          'Make moderator' => Icons.shield_outlined,
                          'Mute speaker' => Icons.mic_off,
                          _ => Icons.chevron_right,
                        }),
                  title: Text(item),
                  onTap: () => Navigator.pop(c, item),
                ),
            ],
          ),
        ),
      );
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

  void chat() => discussionSheet<void>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, refresh) {
        void send() {
          final text = input.text.trim();
          if (text.isEmpty) return;
          refresh(() {
            r.messages.add((_me, text));
            input.clear();
          });
          change(() {});
        }

        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(c).height * .58,
              ),
              child: Column(
                children: [
                  const Text('Discussion chat · Preview'),
                  Expanded(
                    child: ListView(
                      reverse: true,
                      children: [
                        for (final msg in r.messages.reversed)
                          ListTile(
                            title: Text(_people[msg.$1].$1),
                            subtitle: Text(msg.$2),
                          ),
                        if (r.messages.isEmpty)
                          const ListTile(title: Text('Start the conversation')),
                      ],
                    ),
                  ),
                  TextField(
                    controller: input,
                    maxLength: 300,
                    onSubmitted: (_) => send(),
                    decoration: InputDecoration(
                      hintText: 'Write a message',
                      suffixIcon: IconButton(
                        onPressed: send,
                        icon: const Icon(Icons.send),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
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
          padding: const EdgeInsets.symmetric(horizontal: 20),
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

  Widget peer(int i) {
    final who = role(i);
    final speaking = i == _me ? m.mic : i == r.host && !r.muted.contains(i);
    return InkWell(
      onTap: i == _me ? null : () => profile(i),
      child: SizedBox(
        width: 94,
        child: Column(
          children: [
            Stack(
              children: [
                _Face(i, size: 62, active: speaking),
                if (who != _Role.listener)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: speaking ? Colors.teal : Colors.blueGrey,
                      child: Icon(
                        speaking ? Icons.graphic_eq : Icons.mic_off,
                        size: 13,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            Text(
              _people[i].$1,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            Text(
              r.hands.contains(i)
                  ? 'Hand raised'
                  : switch (who) {
                      _Role.host => 'Host',
                      _Role.moderator => 'Moderator',
                      _Role.speaker => 'Speaker',
                      _Role.listener => i == _me ? 'Muted' : '',
                    },
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = participants.where((i) => role(i) != _Role.listener);
    final audience = participants.where((i) => role(i) == _Role.listener);
    final raised = r.hands.contains(_me);
    return PopScope(
      canPop: !joined,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && joined) {
          exit(mini: true);
        }
      },
      child: Scaffold(
        appBar: AppCommonBar(
          title: 'Group Discussion',
          showBack: true,
          actions: [
            if (joined)
              IconButton(
                tooltip: 'Minimize',
                onPressed: () => exit(mini: true),
                icon: const Icon(Icons.keyboard_arrow_down),
              ),
            IconButton(
              tooltip: 'Discussion options',
              onPressed: options,
              icon: const Icon(Icons.more_vert),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text('${r.scope} · ${participants.length} peers'),
              Text(
                r.name,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(r.topic),
              const SizedBox(height: 14),
              const Text('Preview · Audio off', style: TextStyle(fontSize: 12)),
              if (r.ended)
                const Text('Session ended')
              else if (r.date != null) ...[
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text(_when(context, r.date!)),
                ),
                SwitchListTile(
                  title: const Text('Preview reminder'),
                  value: r.reminder,
                  onChanged: (v) {
                    change(() => r.reminder = v);
                    m.log(
                      '${v ? "Reminder set" : "Reminder removed"} · ${r.name}',
                    );
                  },
                ),
                if (r.mine)
                  TextButton(
                    onPressed: () => change(() => r.date = null),
                    child: const Text('Start now'),
                  ),
              ] else ...[
                if (joined && m.role == _Role.host)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Raised hands · ${r.hands.length}'),
                    subtitle: const Text(
                      'Select a peer to manage their request',
                    ),
                    trailing: const Icon(Icons.pan_tool_outlined),
                  ),
                if (joined && m.role == _Role.host)
                  for (final id in r.hands)
                    ActionChip(
                      label: Text(_people[id].$1),
                      onPressed: () => profile(id),
                    ),
                const SizedBox(height: 12),
                Text(
                  'On stage · ${stage.length}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: .06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    runSpacing: 18,
                    children: stage.map(peer).toList(),
                  ),
                ),
                const Divider(height: 32),
                Text(
                  'Just Listening · ${audience.length}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceEvenly,
                  children: audience.map(peer).toList(),
                ),
                if (joined && r.chatAllowed && r.messages.isEmpty)
                  Card(
                    elevation: 0,
                    child: ListTile(
                      leading: const Icon(Icons.forum_outlined),
                      title: const Text('Introduce your business'),
                      subtitle: const Text(
                        'What connection would help you today?',
                      ),
                      onTap: chat,
                    ),
                  ),
                if (r.reaction.isNotEmpty) Text('You reacted ${r.reaction}'),
                if (r.messages.isNotEmpty) Text('You · ${r.messages.last.$2}'),
              ],
            ],
          ),
        ),
        bottomNavigationBar: Material(
          elevation: 12,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (joined)
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (r.chatAllowed)
                          IconButton.filledTonal(
                            tooltip: 'Discussion chat',
                            onPressed: chat,
                            icon: const Icon(Icons.chat_bubble_outline),
                          ),
                        IconButton.filledTonal(
                          tooltip: 'React',
                          onPressed: () async {
                            final emoji = await menu('React', [
                              '👏',
                              '❤️',
                              '💡',
                              '👍',
                            ]);
                            if (emoji != null && mounted) {
                              change(() => r.reaction = emoji);
                            }
                          },
                          icon: const Icon(Icons.favorite_border),
                        ),
                        if (m.role == _Role.listener && r.handAllowed)
                          OutlinedButton.icon(
                            onPressed: () => change(() {
                              if (raised) {
                                r.hands.remove(_me);
                              } else {
                                r.hands.add(_me);
                              }
                            }),
                            icon: const Icon(Icons.pan_tool_outlined),
                            label: Text(raised ? 'Lower hand' : 'Raise hand'),
                          ),
                        if (m.role != _Role.listener)
                          OutlinedButton.icon(
                            onPressed: () => change(() => m.mic = !m.mic),
                            icon: Icon(m.mic ? Icons.mic : Icons.mic_off),
                            label: Text(m.mic ? 'Mute' : 'Unmute'),
                          ),
                      ],
                    ),
                  const SizedBox(height: 6),
                  FilledButton(
                    style: joined
                        ? FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.error,
                            foregroundColor: AppColor.white,
                          )
                        : discussionActionStyle,
                    onPressed: () {
                      if (joined || r.date != null || r.ended) {
                        exit();
                      } else {
                        change(() => m.join(r));
                      }
                    },
                    child: Text(
                      joined
                          ? 'Leave preview'
                          : r.date != null || r.ended
                          ? 'Back to discussions'
                          : r.mine
                          ? 'Start preview'
                          : 'Join as listener',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
