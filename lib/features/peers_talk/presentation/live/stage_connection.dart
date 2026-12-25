part of '../live_rooms.dart';

extension _StageConnection on _LiveStageState {
  /// Shown until the audio is on, and whenever it has to reconnect.
  Widget connectionNotice(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const DiscussionLoader(),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              t.status == 'Reconnecting…'
                  ? 'Reconnecting your audio…'
                  : 'Connecting your audio…',
              style: AppTypography.bodyMedium.copyWith(
                color: DiscussionColors.of(context).muted,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// Shown to the only Peer in Open Mic. Nothing is loading, so nothing spins.
  Widget waitingNotice(BuildContext context) {
    final muted = DiscussionColors.of(context).muted;
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          children: [
            Icon(Icons.waving_hand_outlined, size: 24, color: muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'You’re the first one here. The audio starts when another '
                'Peer joins.',
                style: AppTypography.bodyMedium.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Holds the place of the Peers until the first list arrives.
  Widget peoplePlaceholder(BuildContext context) {
    final fill = DiscussionColors.of(context).skeleton;
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      children: [
        for (var i = 0; i < 4; i++)
          SizedBox(
            width: 68,
            child: Column(
              children: [
                CircleAvatar(radius: 24, backgroundColor: fill),
                const SizedBox(height: 8),
                Container(
                  width: 48,
                  height: 12,
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
