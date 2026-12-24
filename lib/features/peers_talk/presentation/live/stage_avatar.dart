part of '../live_rooms.dart';

class _StageAvatar extends StatelessWidget {
  const _StageAvatar(
    this.user, {
    required this.stage,
    required this.active,
    required this.handRaised,
  });
  final Json user;
  final bool stage, active, handRaised;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        width: 3,
        color: active
            ? AppColor.success
            : Theme.of(context).colorScheme.surface.withValues(alpha: 0),
      ),
    ),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        _Avatar(user, radius: stage ? 32 : 24),
        if (active)
          const Positioned(
            bottom: -4,
            left: 0,
            right: 0,
            child: Center(
              child: CircleAvatar(
                radius: 12,
                backgroundColor: AppColor.success,
                child: Icon(
                  Icons.graphic_eq_rounded,
                  semanticLabel: 'Speaking',
                  size: 20,
                  color: AppColor.white,
                ),
              ),
            ),
          ),
        if (handRaised)
          Positioned(
            top: -4,
            right: -4,
            child: Semantics(
              label: 'Hand raised',
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppColor.warning,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.surface,
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.front_hand_outlined,
                  size: 20,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
