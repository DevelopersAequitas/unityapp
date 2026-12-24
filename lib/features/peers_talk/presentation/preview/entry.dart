part of '../peers_talk.dart';

class PeersTalkEntry extends StatefulWidget {
  const PeersTalkEntry({super.key});
  static void open(BuildContext context) => _open(context, null);

  /// Opens the list with the details of one discussion on top.
  static void openRoom(BuildContext context, String roomId) =>
      _open(context, null, roomId: roomId);

  /// The app's live session, or null where there is none, as in some tests.
  static TalkSession? sessionOf(BuildContext context) =>
      context.findAncestorStateOfType<_SessionState>()?.live;

  /// Shows the discussion the user has just entered.
  static void openLive(BuildContext context) {
    final owner = context.findAncestorStateOfType<_SessionState>();
    final session = owner?.live, hands = owner?.hands;
    if (session == null || hands == null) return;
    openLiveRoom(Navigator.of(context), session, hands);
  }

  static void _open(BuildContext context, _Preview? preview, {String? roomId}) {
    final owner = context.findAncestorStateOfType<_SessionState>();
    final options = owner?.widget;
    final live = owner?.live;
    if (live != null && options != null) {
      openLiveRooms(
        Navigator.of(context),
        LiveRooms(
          live,
          createRoomsBlocs: options.createRoomsBlocs!,
          createHistoryBloc: options.createHistoryBloc,
          ownIndustryId: options.ownIndustryId,
          ownIndustryName: options.ownIndustryName,
          handsBloc: owner!.hands!,
          initialRoomId: roomId,
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => owner != null || preview != null
            ? PeersTalkScreen._(owner?.model ?? preview!)
            : const PeersTalkScreen(),
      ),
    );
  }

  static bool matches(String query) =>
      'group discussion global room live audio networking'.contains(
        query.trim().toLowerCase(),
      );

  @override
  State<PeersTalkEntry> createState() => _EntryState();
}

class _EntryState extends State<PeersTalkEntry> {
  late final owner = context.findAncestorStateOfType<_SessionState>();
  late final model = owner?.model ?? _Preview();
  @override
  void dispose() {
    if (owner == null) model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: model,
    builder: (context, _) => Column(
      children: [
        if (owner == null && model.mini)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _Dock(model),
          ),
        banner(context),
      ],
    ),
  );
}
