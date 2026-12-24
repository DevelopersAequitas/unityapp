part of '../peers_talk.dart';

void _open(NavigatorState nav, _Preview model, _Room room) {
  model.mini = false;
  model.update();
  nav.push(MaterialPageRoute<void>(builder: (_) => _Stage(model, room)));
}

class PeersTalkScreen extends StatefulWidget {
  const PeersTalkScreen({super.key}) : _shared = null;
  const PeersTalkScreen._(this._shared);
  final _Preview? _shared;
  @override
  State<PeersTalkScreen> createState() => _HomeState();
}

class _HomeState extends State<PeersTalkScreen> {
  late final _Preview model;
  bool owns = false;
  final search = TextEditingController();
  String tab = 'Live now', topic = 'All';
  @override
  void initState() {
    super.initState();
    final shared =
        widget._shared ??
        context.findAncestorStateOfType<_SessionState>()?.model;
    owns = shared == null;
    model = shared ?? _Preview();
  }

  @override
  void dispose() {
    search.dispose();
    if (owns) model.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final room = await Navigator.push<_Room>(
      context,
      MaterialPageRoute(builder: (_) => const _Host()),
    );
    if (room == null || !mounted) return;
    setState(() {
      model.rooms.insert(1, room);
      search.clear();
      topic = 'All';
      tab = 'My discussions';
    });
    model.log('Created ${room.name}');
  }

  void refreshView(VoidCallback fn) => setState(fn);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) {
      final rooms = model.rooms.skip(1).where((r) {
        final matches = switch (tab) {
          'Upcoming' => r.date != null && !r.ended,
          'My discussions' => r.mine || r.reminder,
          _ => r.date == null && !r.ended,
        };
        return matches &&
            (topic == 'All' || topic == r.category) &&
            '${r.name} ${r.scope} ${r.topic}'.toLowerCase().contains(
              search.text.trim().toLowerCase(),
            );
      }).toList();
      return Scaffold(
        appBar: AppCommonBar(
          title: 'Group Discussion',
          showBack: Navigator.canPop(context),
          actions: [activityButton(context)],
        ),
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text('Preview • Sample conversations · Audio off'),
              ),
              card(model.rooms.first),
              ...filters(context),
              if (rooms.isEmpty)
                const Text(
                  'No discussions here yet. Try another filter or start a discussion.',
                ),
              ...rooms.map(card),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (model.mini &&
                    context.findAncestorStateOfType<_SessionState>() == null)
                  _Dock(model),
                FilledButton.icon(
                  style: discussionActionStyle,
                  onPressed: create,
                  icon: const Icon(Icons.add),
                  label: const Text('Start a discussion'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
