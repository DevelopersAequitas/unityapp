part of '../live_rooms.dart';

extension _StagePeer on _LiveStageState {
  Widget peer(Json p, RaisedHandsSnapshotEntity handsSnapshot) {
    final user = p['user'];
    if (user is! Json) return const SizedBox.shrink();
    final active =
        t.speaking != null && p['rtc_uid']?.toString() == t.speaking.toString();
    final role = p['role']?.toString() ?? 'listener';
    final stage = role != 'listener';
    final (label, tint) = switch (role) {
      'host' => ('Host', AppColor.primaryBlue),
      'moderator' => ('Moderator', AppColor.primaryPink),
      _ => ('Speaker', AppColor.success),
    };
    final userId = p['user_id']?.toString();
    final handRaised =
        !t.globalRoom &&
        (userId == handsSnapshot.ownUserId
            ? handsSnapshot.isRaised
            : handsSnapshot.raisedUserIds.contains(userId) ||
                  (t.isHost &&
                      handsSnapshot.pendingHands.any(
                        (h) => h.userId == userId,
                      )));
    return SizedBox(
      width: stage ? 94 : 68,
      child: InkWell(
        onTap: () => perform(() => participant(p)),
        child: Column(
          children: [
            _StageAvatar(
              user,
              stage: stage,
              active: active,
              handRaised: handRaised,
            ),
            Text(
              user['display_name']?.toString() ?? 'Peer',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (stage || active)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (stage ? tint : AppColor.success).withValues(
                    alpha: .14,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  stage ? label : 'Speaking',
                  textAlign: TextAlign.center,
                  style: AppTypography.labelSmall.copyWith(
                    color: DiscussionColors.of(context).ink,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
