part of '../peers_talk.dart';

class _Preview extends ChangeNotifier {
  final rooms = _sampleRooms();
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

List<_Room> _sampleRooms() => [
  _Room(
    'Open Mic',
    'Introduce your business and share one connection you’re looking for.',
    'Open for all Peers',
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
