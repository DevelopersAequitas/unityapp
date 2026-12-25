part of '../live_rooms.dart';

extension _StageHeader on _LiveStageState {
  /// What this is, and that it is live.
  Widget stageHeader(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final small = AppTypography.bodySmall.copyWith(color: colors.muted);
    final talking = t.speakingName;
    final topic = talking != null
        ? (talking == 'You' ? 'You’re talking' : '$talking is talking')
        : t.globalRoom
        ? 'Everyone here can talk'
        : t.room?['topic']?.toString().trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const StatusDot(AppColor.success),
                      const SizedBox(width: 8),
                      Text('Live', style: small.copyWith(color: colors.ink)),
                    ],
                  ),
                  if (t.endsAt case final end?) _RoomCountdown(end),
                ],
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(
                  t.name,
                  style: AppTypography.titleLarge.copyWith(color: colors.ink),
                ),
              ),
              if (topic.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(topic, style: small),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: colors.accentFill,
            borderRadius: BorderRadius.circular(16),
          ),
          child: RoomTitleWaveform(
            color: AppColor.primaryBlue,
            isPlaying: t.speaking != null,
          ),
        ),
      ],
    );
  }
}
