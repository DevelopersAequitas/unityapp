part of '../live_rooms.dart';

extension _StageControls on _LiveStageState {
  Widget stageControls(BuildContext context, RaisedHandsState handsState) =>
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 12,
            runSpacing: 8,
            children: [
              if (t.canSpeak)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    minimumSize: const Size(130, 48),
                  ),
                  onPressed: busy
                      ? null
                      : () => perform(() => t.setMic(!t.mic, report: true)),
                  icon: Icon(
                    t.mic ? Icons.mic_none_outlined : Icons.mic_off_outlined,
                  ),
                  label: Text(t.mic ? 'Mute' : 'Unmute'),
                )
              else if (t.role == 'listener' &&
                  t.handsAllowed &&
                  t.invitation == null)
                OutlinedButton.icon(
                  onPressed:
                      busy || t.changingHand || handsState.snapshot.isRaised
                      ? null
                      : () => widget.handsBloc.add(
                          const RaisedHandSetRequested(true),
                        ),
                  icon: Icon(
                    handsState.snapshot.isRaised
                        ? Icons.hourglass_empty_rounded
                        : Icons.front_hand_outlined,
                  ),
                  label: Text(
                    handsState.snapshot.isRaised
                        ? 'Waiting for the host'
                        : 'Raise hand',
                  ),
                ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColor.primaryPink,
                  foregroundColor: AppColor.white,
                  minimumSize: const Size(130, 48),
                ),
                icon: const Icon(Icons.call_end_outlined),
                onPressed: () => perform(leaveRoom),
                label: const Text('Leave'),
              ),
            ],
          ),
        ),
      );
}
