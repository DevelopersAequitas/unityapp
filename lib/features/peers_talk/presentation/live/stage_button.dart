part of '../live_rooms.dart';

/// A round control with its name underneath, for the bar at the bottom.
class _StageButton extends StatelessWidget {
  const _StageButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
    this.size = 48,
    this.fill,
    this.ink,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final VoidCallback? onTap;
  final double size;
  final Color? fill, ink;

  /// How many are new. Nothing is shown for 0.
  final int badge;

  @override
  Widget build(BuildContext context) {
    final colors = DiscussionColors.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final circle = AnimatedContainer(
      duration: duration,
      curve: Curves.easeInOut,
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: fill ?? colors.panel,
        shape: CircleBorder(
          side: BorderSide(
            color: fill == null ? colors.border : AppColor.transparent,
          ),
        ),
      ),
      child: Icon(icon, size: 24, color: ink ?? colors.ink),
    );
    final button = Badge(
      isLabelVisible: badge > 0,
      backgroundColor: AppColor.primaryPink,
      textColor: AppColor.white,
      label: Text(badge > 9 ? '9+' : '$badge', semanticsLabel: '$badge new'),
      child: circle,
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (tooltip case final tooltip?)
                Tooltip(message: tooltip, child: button)
              else
                button,
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTypography.bodySmall.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
