part of 'peers_talk.dart';

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String title = '',
      description = '',
      category = _topics.first,
      scope = 'Public';
  DateTime? date;
  bool hands = true, chat = true;
  final roles = <int, String>{};
  Future<void> schedule() async {
    final d = await discussionSchedule(context, date);
    if (d == null || !mounted) return;
    if (!d.isAfter(DateTime.now())) {
      _notice(context, 'Choose a future time.');
      return;
    }
    setState(() => date = d);
  }

  Set<int> ids(String role) =>
      roles.keys.where((i) => roles[i] == role).toSet();
  @override
  Widget build(BuildContext context) {
    final reserved = title.toLowerCase() == 'global room';
    return Scaffold(
      appBar: const AppCommonBar(
        title: 'Create a Group Discussion',
        showBack: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Private preview on this device. No invitations will be sent.',
            ),
            TextField(
              maxLength: 70,
              onChanged: (s) => setState(() => title = s.trim()),
              decoration: InputDecoration(
                labelText: 'Discussion title',
                errorText: reserved
                    ? 'Reserved for the shared discussion'
                    : null,
              ),
            ),
            TextField(
              maxLength: 240,
              maxLines: 2,
              onChanged: (s) => description = s.trim(),
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            Text('Industry', style: Theme.of(context).textTheme.titleMedium),
            Wrap(
              spacing: 6,
              children: [
                for (final c in _topics)
                  DiscussionChoiceChip(
                    label: c,
                    selected: category == c,
                    onTap: () => setState(() => category = c),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Who can join?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final c in _scopes)
                  DiscussionChoiceChip(
                    label: c,
                    selected: scope == c,
                    onTap: () => setState(() {
                      scope = c;
                      if (scope != 'Private') roles.clear();
                    }),
                  ),
              ],
            ),
            if (scope == 'Circle')
              const Text('Manufacturing Circle')
            else if (scope == 'Chapter')
              const Text('Ahmedabad Chapter')
            else if (scope == 'Private')
              const Text('Only invited peers can enter.'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month),
              title: Text(date == null ? 'Start now' : _when(context, date!)),
              subtitle: const Text('Tap to schedule in your local time'),
              onTap: schedule,
              trailing: date == null
                  ? null
                  : IconButton(
                      onPressed: () => setState(() => date = null),
                      icon: const Icon(Icons.close),
                    ),
            ),
            if (scope == 'Private')
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text('Invite peers · ${roles.length}'),
                subtitle: const Text(
                  'Choose listeners, speakers and moderators',
                ),
                children: [
                  for (int i = 0; i < _me; i++)
                    DiscussionChoice(
                      leading: _Face(i, size: 30),
                      title: _people[i].$1,
                      value: roles[i] ?? 'Skip',
                      options: {
                        for (final role in [
                          'Skip',
                          'Listener',
                          'Speaker',
                          'Moderator',
                        ])
                          role: role,
                      },
                      onChanged: (v) => setState(() {
                        if (v == 'Skip') {
                          roles.remove(i);
                        } else {
                          roles[i] = v;
                        }
                      }),
                    ),
                ],
              ),
            SwitchListTile(
              title: const Text('Allow raised hands'),
              value: hands,
              onChanged: (v) => setState(() => hands = v),
            ),
            SwitchListTile(
              title: const Text('Enable discussion chat'),
              value: chat,
              onChanged: (v) => setState(() => chat = v),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: discussionActionStyle,
            onPressed: title.isEmpty || reserved
                ? null
                : () {
                    if (date != null && !date!.isAfter(DateTime.now())) {
                      _notice(context, 'Choose a future time.');
                      return;
                    }
                    if (scope == 'Private' && roles.isEmpty) {
                      _notice(context, 'Invite at least one peer.');
                      return;
                    }
                    Navigator.pop(
                      context,
                      _Room(
                        title,
                        description.isEmpty ? 'Hosted by you' : description,
                        switch (scope) {
                          'Circle' => 'Manufacturing Circle',
                          'Chapter' => 'Ahmedabad Chapter',
                          _ => scope,
                        },
                        category,
                        date: date,
                        mine: true,
                        handAllowed: hands,
                        chatAllowed: chat,
                        speakers: ids('Speaker'),
                        mods: ids('Moderator'),
                        guests: roles.keys.toSet(),
                      ),
                    );
                  },
            child: Text(date == null ? 'Create preview' : 'Schedule preview'),
          ),
        ),
      ),
    );
  }
}
