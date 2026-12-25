part of '../live_rooms.dart';

/// [none] is a listener, who has no microphone to show.
enum _PeerMic { none, off, on }

/// A Peer's photo with a ring while they talk, and their microphone.
class _StageAvatar extends StatelessWidget {
  const _StageAvatar(
    this.user, {
    required this.radius,
    required this.isTalking,
    required this.mic,
    required this.handRaised,
  });

  final Json user;
  final double radius;
  final bool isTalking, handRaised;
  final _PeerMic mic;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: 3,
          color: isTalking ? AppColor.success : AppColor.transparent,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _Avatar(user, radius: radius),
          if (mic != _PeerMic.none)
            Positioned(
              // Further out on a small photo, to leave the face clear.
              right: radius < 32 ? -12 : -4,
              bottom: radius < 32 ? -8 : -4,
              child: _badge(
                context,
                isTalking
                    ? Icons.graphic_eq_rounded
                    : mic == _PeerMic.on
                    ? Icons.mic_none_outlined
                    : Icons.mic_off_outlined,
                label: isTalking
                    ? 'Speaking'
                    : mic == _PeerMic.on
                    ? 'Mic on'
                    : 'Muted',
                fill: isTalking
                    ? AppColor.success
                    : mic == _PeerMic.on
                    ? AppColor.primaryBlue
                    : Theme.of(context).colorScheme.surface,
                ink: mic == _PeerMic.on ? AppColor.white : colors.muted,
              ),
            ),
          if (handRaised)
            Positioned(
              top: -4,
              right: -4,
              child: _badge(
                context,
                Icons.front_hand_outlined,
                label: 'Hand raised',
                fill: AppColor.warning,
                ink: AppColor.lightTextPrimary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _badge(
    BuildContext context,
    IconData icon, {
    required String label,
    required Color fill,
    required Color ink,
  }) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: Border.all(color: DiscussionColors.of(context).border),
    ),
    child: Icon(icon, size: 20, color: ink, semanticLabel: label),
  );
}
