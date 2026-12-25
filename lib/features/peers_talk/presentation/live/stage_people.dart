part of '../live_rooms.dart';

extension _StagePeople on _LiveStageState {
  List<Widget> stagePeople(
    BuildContext context,
    RaisedHandsState handsState,
    double width,
  ) => [
    const SizedBox(height: 24),
    if (!t.globalRoom) ...[
      Row(
        children: [
          Expanded(
            child: Text(
              'On stage',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          _countPill(context, t.stage.length),
        ],
      ),
      const SizedBox(height: 8),
      if (t.stage.isEmpty)
        const Center(child: Text('No one’s speaking yet. Say hi!'))
      else
        ...peerRows(
          context,
          t.stage,
          handsState.snapshot,
          t.stage.length <= 2 ? _PeerSize.large : _PeerSize.medium,
          width,
        ),
    ],
    if (handsState.status == RaisedHandsStatus.error &&
        handsState.errorMessage != null)
      Text(handsState.errorMessage!),
    if (t.isHost && !t.globalRoom) ...[
      const SizedBox(height: 12),
      for (final hand in handsState.snapshot.pendingHands)
        raisedHandCard(hand, handsState),
    ],
    if (!t.globalRoom) const SizedBox(height: 24),
    Row(
      children: [
        Expanded(
          child: Text(
            t.globalRoom ? 'In Open Mic' : 'Listening',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        _countPill(context, t.audienceCount),
      ],
    ),
    const SizedBox(height: 8),
    if (!t.peopleLoaded)
      peoplePlaceholder(context)
    else
      ...peerRows(
        context,
        t.audience,
        handsState.snapshot,
        _audienceSize,
        width,
      ),
    if (t.hasMorePeople)
      _MorePeers(key: ValueKey(t.loadedPages), t.loadMorePeople),
    if (t.globalRoom && t.canSpeak && !t.mic && t.audienceCount <= 4) ...[
      const SizedBox(height: 16),
      Text(
        'You’re on mute. Tap the mic to talk.',
        textAlign: TextAlign.center,
        style: AppTypography.bodySmall.copyWith(
          color: DiscussionColors.of(context).muted,
        ),
      ),
    ],
  ];

  /// Goes by everyone in the room, so tiles do not shrink while more load.
  _PeerSize get _audienceSize => !t.globalRoom || t.audienceCount > 12
      ? _PeerSize.small
      : t.audienceCount > 4
      ? _PeerSize.medium
      : _PeerSize.large;

  Widget raisedHandCard(RaisedHandEntity hand, RaisedHandsState handsState) =>
      RaisedHandRequestCard(
        hand: hand,
        isProcessing: handsState.workingRequestIds.contains(hand.id),
        onApprove: () => widget.handsBloc.add(
          RaisedHandDecisionRequested(requestId: hand.id, approve: true),
        ),
        onDecline: () => widget.handsBloc.add(
          RaisedHandDecisionRequested(requestId: hand.id, approve: false),
        ),
      );
}
