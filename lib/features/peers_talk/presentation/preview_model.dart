part of 'peers_talk.dart';

const _people = [
  ('Asha', 'Export consultant', 'Ahmedabad'),
  ('Amit', 'Industrial design', 'Pune'),
  ('Neha', 'Sustainable packaging', 'Surat'),
  ('Dev', 'Freight logistics', 'Mumbai'),
  ('Riya', 'Retail partnerships', 'Delhi'),
  ('Jay', 'Product engineering', 'Vadodara'),
  ('Mira', 'Business finance', 'Rajkot'),
  ('You', 'Preview profile', 'Peers Global'),
];
const _me = 7;
const _topics = ['Networking', 'Manufacturing', 'Startups', 'Finance'];
const _scopes = ['Public', 'Circle', 'Chapter', 'Private'];

enum _Role { listener, speaker, moderator, host }

class _Room {
  _Room(
    this.name,
    this.topic,
    this.scope,
    this.category, {
    this.date,
    this.mine = false,
    this.global = false,
    this.handAllowed = true,
    this.chatAllowed = true,
    Set<int>? speakers,
    Set<int>? mods,
    Set<int>? guests,
  }) : stage = {if (!mine) 0, if (!mine) 1, ...?speakers, ...?mods},
       moderators = {...?mods},
       invited = {...?guests},
       host = mine ? _me : 0;
  final String name, topic, scope, category;
  final bool mine, global, handAllowed, chatAllowed;
  DateTime? date;
  bool reminder = false, ended = false;
  int host;
  final Set<int> stage, moderators, invited;
  final hands = <int>{}, muted = <int>{}, removed = <int>{};
  final messages = <(int, String)>[];
  String reaction = '';
  int get count => (mine ? invited.union(stage).length : 7) - removed.length;
  _Role role(int i) => i == host
      ? _Role.host
      : moderators.contains(i)
      ? _Role.moderator
      : stage.contains(i)
      ? _Role.speaker
      : _Role.listener;
}

class _Preview extends ChangeNotifier {
  final rooms = _sampleRooms();
  static List<_Room> _sampleRooms() => [
    _Room(
      'Global Room',
      'Introduce your business and share one connection you’re looking for.',
      'Open to all Peers',
      'Networking',
      global: true,
      mods: {2},
    ),
    _Room(
      'Finding export partners',
      'Meet distributors and discuss your first overseas order.',
      'Manufacturing Circle',
      'Manufacturing',
    ),
    _Room(
      'Your first ten clients',
      'Share a referral that helped you win a customer.',
      'Ahmedabad Chapter',
      'Startups',
      date: DateTime.now().add(const Duration(days: 1)),
    ),
    _Room(
      'Funding a new venture',
      'Compare working capital options with other founders.',
      'Public',
      'Finance',
    ),
    _Room(
      'Packaging partners',
      'Find sustainable suppliers for your next product.',
      'Manufacturing Circle',
      'Manufacturing',
      date: DateTime.now().add(const Duration(days: 2)),
    ),
  ];
  final connections = <int>{}, blocked = <int>{};
  final activity = <String>[];
  _Room? active;
  _Role role = _Role.listener;
  bool mini = false, mic = false;
  bool get manages => role == _Role.host || role == _Role.moderator;
  void update() => notifyListeners();
  void log(String text) {
    activity.insert(0, text);
    update();
  }

  void join(_Room r) {
    active = r;
    mini = false;
    mic = false;
    role = r.mine ? _Role.host : _Role.listener;
    if (r.mine && r.hands.isEmpty) {
      r.hands.addAll(
        r.invited
            .where((i) => !r.stage.contains(i) && !r.removed.contains(i))
            .take(1),
      );
    }
    update();
  }

  void reset() {
    rooms
      ..clear()
      ..addAll(_sampleRooms());
    connections.clear();
    blocked.clear();
    activity.clear();
    leave();
  }

  void leave() {
    active?.hands.remove(_me);
    active = null;
    mini = false;
    mic = false;
    update();
  }
}

class _Face extends StatelessWidget {
  const _Face(this.id, {this.size = 42, this.active = false});
  final int id;
  final double size;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: size / 2,
      backgroundColor: const [
        Color(0xff234494),
        Color(0xff8b365e),
        Color(0xff086b62),
        Color(0xff6946aa),
        Color(0xffa24d23),
        Color(0xff2d587c),
        Color(0xff674057),
        Color(0xff284065),
      ][id],
      child: Text(
        _people[id].$1[0],
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * .44,
        ),
        textScaler: TextScaler.noScaling,
      ),
    );
    if (!active) {
      return Padding(padding: const EdgeInsets.all(4), child: avatar);
    }
    return _Pulse(child: avatar);
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: widget.child,
    builder: (context, child) => Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xff059669), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0x4010b981),
            blurRadius: 4 + controller.value * 8,
            spreadRadius: controller.value * 4,
          ),
        ],
      ),
      child: child,
    ),
  );
}

String _when(BuildContext context, DateTime d) =>
    '${MaterialLocalizations.of(context).formatMediumDate(d)} · ${TimeOfDay.fromDateTime(d).format(context)}';
void _notice(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
