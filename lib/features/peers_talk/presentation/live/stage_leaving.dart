part of '../live_rooms.dart';

extension _StageLeaving on _LiveStageState {
  Future<void> leaveRoom() async {
    if (t.isHost) {
      final choice = await discussionSheet<String>(
        context: context,
        builder: (sheet) => ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Leave GD'),
              onTap: () => Navigator.pop(sheet, 'leave'),
            ),
            ListTile(
              textColor: AppColor.primaryPink,
              iconColor: AppColor.primaryPink,
              leading: const Icon(Icons.call_end_outlined),
              title: const Text('End GD for everyone'),
              onTap: () => Navigator.pop(sheet, 'end'),
            ),
          ],
        ),
      );
      if (!mounted || session != t.session || choice == null) return;
      if (choice == 'end') {
        if (t.isHost &&
            await confirmDiscussion(context, 'End this GD for everyone?') &&
            mounted &&
            session == t.session &&
            t.isHost) {
          await t.act(ApiEndpoints.peersTalkEnd);
          if (mounted && session != t.session) {
            Navigator.pop(context);
          }
        }
        return;
      }
    }
    unawaited(t.leave());
    Navigator.pop(context);
  }
}
