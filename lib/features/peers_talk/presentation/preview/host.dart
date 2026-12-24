part of '../peers_talk.dart';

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

  void refreshView(VoidCallback fn) => setState(fn);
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
            ...hostScope(context),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_outlined),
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
            if (scope == 'Private') hostInvites(),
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: hostSubmit(context, reserved: reserved),
        ),
      ),
    );
  }
}
