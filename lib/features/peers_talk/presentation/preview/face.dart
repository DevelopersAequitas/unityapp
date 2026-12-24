part of '../peers_talk.dart';

class _Face extends StatelessWidget {
  const _Face(this.id, {this.size = 48, this.active = false});
  final int id;
  final double size;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final avatar = CircleAvatar(
      radius: size / 2,
      backgroundColor: const [
        AppColor.primaryBlue,
        AppColor.primaryPink,
        AppColor.creativeNavy,
        AppColor.lightTextMuted,
        AppColor.secondaryBlue,
        AppColor.lightTextSecondary,
        AppColor.primaryPink,
        AppColor.creativeNavy,
      ][id],
      child: Text(
        _people[id].$1[0],
        style: TextStyle(
          color: AppColor.white,
          fontWeight: FontWeight.w500,
          fontSize: size * .44,
        ),
        textScaler: TextScaler.noScaling,
      ),
    );
    if (!active) {
      return Padding(padding: const EdgeInsets.all(4), child: avatar);
    }
    return _Pulse(child: avatar);
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.stop();
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    child: widget.child,
    builder: (context, child) => Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColor.success,
          width: 2,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.success.withValues(alpha: .25),
            blurRadius: 4 + controller.value * 8,
            spreadRadius: controller.value * 4,
          ),
        ],
      ),
      child: child,
    ),
  );
}
