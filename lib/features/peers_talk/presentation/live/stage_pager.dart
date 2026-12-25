part of '../live_rooms.dart';

extension _StagePager on _LiveStageState {
  Widget _countPill(BuildContext context, Object count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    decoration: BoxDecoration(
      color: DiscussionColors.of(context).accentFill,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      '$count',
      style: TextStyle(
        color: DiscussionColors.of(context).ink,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

/// At the end of the list. It is only built when it is about to be seen, which
/// is when the next Peers are needed.
class _MorePeers extends StatefulWidget {
  const _MorePeers(this.load, {super.key});
  final Future<bool> Function() load;

  @override
  State<_MorePeers> createState() => _MorePeersState();
}

class _MorePeersState extends State<_MorePeers> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.load();
    if (mounted && !loaded) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Center(
      child: _failed
          ? TextButton(
              onPressed: () {
                setState(() => _failed = false);
                _load();
              },
              child: const Text('Show more Peers'),
            )
          : const DiscussionLoader(),
    ),
  );
}
