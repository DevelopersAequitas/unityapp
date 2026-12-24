part of '../peers_talk.dart';

class PeersTalkEntry extends StatefulWidget {
  const PeersTalkEntry({super.key});
  static void open(BuildContext context) => _open(context, null);
  static void _open(BuildContext context, _Preview? preview) {
    final owner = context.findAncestorStateOfType<_SessionState>();
    final options = owner?.widget;
    final live = owner?.live;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => live != null && options != null
            ? LiveRooms(
                live,
                createRoomsBlocs: options.createRoomsBlocs!,
                createHistoryBloc: options.createHistoryBloc,
                ownIndustryId: options.ownIndustryId,
                ownIndustryName: options.ownIndustryName,
                handsBloc: owner!.hands!,
              )
            : owner != null || preview != null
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
