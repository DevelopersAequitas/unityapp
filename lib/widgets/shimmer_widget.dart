import 'package:flutter/material.dart';

class ShimmerWidget extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  const ShimmerWidget({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFF0F0F0),
    this.highlightColor = const Color(0xFFFFFFFF),
  });

  @override
  State<ShimmerWidget> createState() => _ShimmerWidgetState();

  static Widget rectangular({
    required double height,
    double width = double.infinity,
    BorderRadius? borderRadius,
    Color baseColor = const Color(0xFFE2E8F0),
    Color highlightColor = const Color(0xFFF8FAFC),
  }) {
    return ShimmerWidget(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: borderRadius ?? BorderRadius.circular(8),
        ),
      ),
    );
  }

  static Widget circular({
    required double size,
    Color baseColor = const Color(0xFFE2E8F0),
    Color highlightColor = const Color(0xFFF8FAFC),
  }) {
    return ShimmerWidget(
      baseColor: baseColor,
      highlightColor: highlightColor,
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          color: baseColor,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _ShimmerWidgetState extends State<ShimmerWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -2.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ShaderMask(
          shaderCallback: (bounds) {
            final double progress = _animation.value;
            return LinearGradient(
              begin: Alignment(progress - 1, 0),
              end: Alignment(progress, 0),
              colors: [
                widget.baseColor,
                widget.baseColor,
                widget.highlightColor,
                widget.highlightColor,
                widget.baseColor,
                widget.baseColor,
              ],
              stops: const [
                0.0,
                0.3,
                0.4,
                0.6,
                0.7,
                1.0,
              ],
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}

class ShimmerContainer extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;
  final Color? color;

  const ShimmerContainer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerWidget(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? const Color(0xFFF0F0F0),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

