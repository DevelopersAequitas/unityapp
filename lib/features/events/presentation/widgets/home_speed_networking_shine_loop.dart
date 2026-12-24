import 'package:flutter/material.dart';

/// Drives every shine on the card: a pass from -1 to 1, then a short rest.
/// It stays at -1, out of sight, when the phone asks for less motion.
class HomeSpeedNetworkingShineLoop extends StatefulWidget {
  const HomeSpeedNetworkingShineLoop({super.key, required this.builder});

  final Widget Function(BuildContext context, Animation<double> pass) builder;

  @override
  State<HomeSpeedNetworkingShineLoop> createState() =>
      _HomeSpeedNetworkingShineLoopState();
}

class _HomeSpeedNetworkingShineLoopState
    extends State<HomeSpeedNetworkingShineLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final Animation<double> _pass = _loop.drive(
    Tween<double>(
      begin: -1,
      end: 1,
    ).chain(CurveTween(curve: const Interval(0, 0.5, curve: Curves.easeInOut))),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.reset();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _pass);
}
