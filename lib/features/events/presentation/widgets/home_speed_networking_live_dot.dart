import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';

/// A softly blinking dot. It stays still when the phone asks for less motion.
class HomeSpeedNetworkingLiveDot extends StatefulWidget {
  const HomeSpeedNetworkingLiveDot({super.key});

  @override
  State<HomeSpeedNetworkingLiveDot> createState() =>
      _HomeSpeedNetworkingLiveDotState();
}

class _HomeSpeedNetworkingLiveDotState extends State<HomeSpeedNetworkingLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _blink.value = 1;
    } else if (!_blink.isAnimating) {
      _blink.repeat(min: 0.35, max: 1, reverse: true);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _blink,
    child: Container(
      width: 12,
      height: 12,
      decoration: const BoxDecoration(
        color: AppColor.white,
        shape: BoxShape.circle,
      ),
    ),
  );
}
