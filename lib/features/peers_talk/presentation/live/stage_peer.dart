part of '../live_rooms.dart';

/// How much room each Peer gets. Few Peers get more.
enum _PeerSize {
  large(columns: 2, radius: 48),
  medium(columns: 3, radius: 32),
  small(columns: 4, radius: 24);

  const _PeerSize({required this.columns, required this.radius});
  final int columns;
  final double radius;
}

extension _StagePeer on _LiveStageState {
  /// One widget for each row, so a full room only builds the rows on screen.
  List<Widget> peerRows(
    BuildContext context,
    List<Json> peers,
    RaisedHandsSnapshotEntity hands,
    _PeerSize size,
    double maxWidth,
  ) {
    const gap = 12.0;
    // Large text needs wider tiles, a wide screen fits more of them.
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.4;
    final columns = maxWidth >= 560
        ? size.columns * 2
        : isLargeText && size != _PeerSize.large
        ? size.columns - 1
        : size.columns;
    final width = ((maxWidth - gap * (columns - 1)) / columns).floorToDouble();
    final shown = peers.where((p) => p['user'] is Json).toList();
    // Short rows sit in the middle, except under a full one.
    final alignment = shown.length > columns
        ? MainAxisAlignment.start
        : MainAxisAlignment.center;
    return [
      for (var start = 0; start < shown.length; start += columns)
        Padding(
          padding: const EdgeInsets.only(bottom: gap),
          child: Builder(
            builder: (context) {
              final row = Row(
                mainAxisAlignment: alignment,
                crossAxisAlignment: size == _PeerSize.large
                    ? CrossAxisAlignment.stretch
                    : CrossAxisAlignment.start,
                spacing: gap,
                children: [
                  for (final p in shown.skip(start).take(columns))
                    SizedBox(
                      width: width,
                      child: _tile(context, p, hands, size),
                    ),
                ],
              );
              return size == _PeerSize.large
                  ? IntrinsicHeight(child: row)
                  : row;
            },
          ),
        ),
    ];
  }

  bool _handRaised(Json p, RaisedHandsSnapshotEntity hands) {
    if (t.globalRoom) return false;
    final id = p['user_id']?.toString();
    if (id == hands.ownUserId) return hands.isRaised;
    return hands.raisedUserIds.contains(id) ||
        t.isHost && hands.pendingHands.any((hand) => hand.userId == id);
  }

  Widget _tile(
    BuildContext context,
    Json p,
    RaisedHandsSnapshotEntity hands,
    _PeerSize size,
  ) {
    final user = p['user'] as Json;
    final isMe = p['user_id'] == t.snapshot['my_participant']?['user_id'];
    final canTalk = p['can_publish_audio'] == true;
    final isTalking =
        t.speaking != null &&
        p['rtc_uid']?.toString() == t.speaking.toString() &&
        (!isMe || t.mic);
    final isMuted = isMe ? !t.mic : p['is_muted'] != false;
    return _PeerTile(
      user: user,
      size: size,
      isTalking: isTalking,
      mic: !canTalk
          ? _PeerMic.none
          : isMuted && !isTalking
          // Nearly everyone in a full room is muted, so only open mics show.
          ? (size == _PeerSize.small ? _PeerMic.none : _PeerMic.off)
          : _PeerMic.on,
      handRaised: _handRaised(p, hands),
      detail: isMe
          ? 'You'
          : switch (p['role']) {
              'host' => 'Host',
              'moderator' => 'Moderator',
              'speaker' => 'Speaker',
              _ =>
                size == _PeerSize.large
                    ? user['company_name']?.toString().trim() ?? ''
                    : '',
            },
      onTap: () => perform(() => participant(p)),
    );
  }
}

class _PeerTile extends StatelessWidget {
  const _PeerTile({
    required this.user,
    required this.size,
    required this.isTalking,
    required this.mic,
    required this.handRaised,
    required this.detail,
    required this.onTap,
  });

  final Json user;
  final _PeerSize size;
  final bool isTalking, handRaised;
  final _PeerMic mic;
  final String detail;
  final VoidCallback onTap;

  /// First names only in a full room. The whole name is one tap away.
  Widget _name(DiscussionColors colors) {
    final name = user['display_name']?.toString().trim() ?? '';
    final full = name.isEmpty ? 'Peer' : name;
    final style =
        (size == _PeerSize.large
                ? AppTypography.bodyLarge
                : AppTypography.bodySmall)
            .copyWith(color: colors.ink, fontWeight: FontWeight.w500);
    if (size == _PeerSize.small) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          full.split(RegExp(r'\s+')).first,
          semanticsLabel: full,
          maxLines: 1,
          style: style,
        ),
      );
    }
    return Text(
      full,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final isLarge = size == _PeerSize.large;
    return Material(
      color: isLarge ? colors.panel : AppColor.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: !isLarge
              ? AppColor.transparent
              : isTalking
              ? AppColor.success
              : colors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: isLarge
              ? const EdgeInsets.symmetric(horizontal: 8, vertical: 16)
              : const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              _StageAvatar(
                user,
                radius: size.radius,
                isTalking: isTalking,
                mic: mic,
                handRaised: handRaised,
              ),
              const SizedBox(height: 8),
              _name(colors),
              if (detail.isNotEmpty)
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(color: colors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
