part of '../peers_talk.dart';

class _DockInfo extends StatelessWidget {
  const _DockInfo({required this.name, required this.status});
  final String name, status;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: _Dock.titleStyle.copyWith(color: colors.ink),
        ),
        Text(
          status,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall.copyWith(
            color: colors.muted,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

/// Moves only while someone talks, and counts new chat messages.
class _DockWave extends StatelessWidget {
  const _DockWave({required this.isPlaying, required this.unread});
  final bool isPlaying;
  final int unread;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: unread > 0,
    backgroundColor: AppColor.primaryPink,
    textColor: AppColor.white,
    label: Text(unread > 9 ? '9+' : '$unread'),
    child: Container(
      width: _Dock._wave,
      height: _Dock._wave,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DiscussionColors.of(context).accentFill,
        shape: BoxShape.circle,
      ),
      child: FittedBox(
        child: RoomTitleWaveform(
          color: AppColor.primaryBlue,
          isPlaying: isPlaying,
        ),
      ),
    ),
  );
}
