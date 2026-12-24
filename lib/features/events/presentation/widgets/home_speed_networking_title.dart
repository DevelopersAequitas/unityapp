import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import 'home_speed_networking_shine_loop.dart';

/// The event title, in full, in the brand gradient with a passing shine. On the
/// blue live card it is white, since the gradient could not be read there.
class HomeSpeedNetworkingTitle extends StatelessWidget {
  const HomeSpeedNetworkingTitle({
    super.key,
    required this.title,
    required this.isLive,
  });

  final String title;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // The brand colours are too deep for text on the dark surface.
    final lift = isDark ? 0.45 : 0.0;
    final colors = isLive
        ? const [AppColor.white, AppColor.white]
        : [
            Color.lerp(AppColor.primaryBlue, AppColor.white, lift)!,
            Color.lerp(AppColor.primaryPink, AppColor.white, lift)!,
          ];
    final shine = isLive
        ? AppColor.primaryBlue.withValues(alpha: 0.45)
        : AppColor.white.withValues(alpha: 0.6);
    final clear = shine.withValues(alpha: 0);

    final text = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: LinearGradient(colors: colors).createShader,
      child: Text(
        title,
        style: AppTypography.titleSmall.copyWith(
          color: AppColor.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    return RepaintBoundary(
      child: HomeSpeedNetworkingShineLoop(
        builder: (context, pass) => AnimatedBuilder(
          animation: pass,
          child: text,
          builder: (context, text) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: LinearGradient(
              colors: [clear, shine, clear],
              stops: const [0.3, 0.5, 0.7],
              transform: _Slide(pass.value),
            ).createShader,
            child: text,
          ),
        ),
      ),
    );
  }
}

/// Moves a gradient sideways by a share of its own width.
class _Slide extends GradientTransform {
  const _Slide(this.share);

  final double share;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * share, 0, 0);
}
