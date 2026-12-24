part of '../live_rooms.dart';

extension _StagePeople on _LiveStageState {
  List<Widget> stagePeople(BuildContext context, RaisedHandsState handsState) =>
      [
        const SizedBox(height: 12),
        if (!t.globalRoom) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'On stage',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              _countPill(context, t.stage.length),
            ],
          ),
          const SizedBox(height: 8),
          if (t.stage.isEmpty)
            const Center(child: Text('No one’s speaking yet. Say hi!'))
          else
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              runSpacing: 12,
              children: t.stage
                  .map((participant) => peer(participant, handsState.snapshot))
                  .toList(),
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
        const SizedBox(height: 12),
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
          Wrap(
            alignment: WrapAlignment.spaceEvenly,
            runSpacing: 12,
            children: t.audience
                .map((participant) => peer(participant, handsState.snapshot))
                .toList(),
          ),
        if (t.lastPage > 1) stagePager(),
      ];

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
