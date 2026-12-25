part of '../live_rooms.dart';

extension _StageNotices on _LiveStageState {
  List<Widget> stageNotices(BuildContext context, String? invite) => [
    stageHeader(context),
    if (t.waiting)
      waitingNotice(context)
    else if (t.status != 'Connected')
      connectionNotice(context),
    if (!t.globalRoom && t.handApproved && t.canSpeak)
      Card(
        color: AppColor.success.withValues(alpha: .12),
        child: ListTile(
          leading: const Icon(
            Icons.check_circle_outline,
            color: AppColor.success,
          ),
          title: const Text('You’re up!'),
          subtitle: const Text('Unmute when you’re ready.'),
          trailing: IconButton(
            tooltip: 'Dismiss',
            onPressed: t.dismissHandApproval,
            icon: const Icon(Icons.close),
          ),
        ),
      ),
    if (t.error.isNotEmpty)
      ListTile(
        title: Text(t.error),
        trailing: TextButton(onPressed: t.sync, child: const Text('Retry')),
      ),
    if (invite != null)
      Card(
        child: Column(
          children: [
            const Text('The host wants to hear from you'),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => perform(() => t.refresh(accept: invite)),
                  child: const Text('Join on mute'),
                ),
                TextButton(
                  onPressed: () => perform(
                    () => t.act(
                      ApiEndpoints.peersTalkSpeakerInviteDecline(
                        segment(invite),
                      ),
                    ),
                  ),
                  child: const Text('Decline'),
                ),
              ],
            ),
          ],
        ),
      ),
  ];
}
