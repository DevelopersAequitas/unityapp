import 'package:flutter/material.dart';

import 'home_speed_networking_shine_loop.dart';

/// A band of light that keeps passing over a button.
class HomeSpeedNetworkingShine extends StatelessWidget {
  const HomeSpeedNetworkingShine({
    super.key,
    required this.color,
    required this.borderRadius,
    required this.child,
  });

  final Color color;
  final BorderRadius borderRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clear = color.withValues(alpha: 0);
    final band = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [clear, color, clear],
          stops: const [0.2, 0.5, 0.8],
        ),
      ),
    );
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            child,
            Positioned.fill(
              child: IgnorePointer(
                child: HomeSpeedNetworkingShineLoop(
                  builder: (context, pass) => AnimatedBuilder(
                    animation: pass,
                    child: band,
                    builder: (context, band) => FractionalTranslation(
                      translation: Offset(pass.value, 0),
                      child: band,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
