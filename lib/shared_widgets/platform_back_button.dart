import 'package:flutter/material.dart';

/// App bar back button using the iOS-style `<` chevron on all platforms.
class PlatformBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final double? iconSize;

  const PlatformBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.iconSize,
  });

  static const IconData backIcon = Icons.arrow_back_ios;

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? Theme.of(context).iconTheme.color;

    return IconButton(
      icon: Icon(
        backIcon,
        color: iconColor,
        size: iconSize ?? 20,
      ),
      onPressed: onPressed ?? () => Navigator.maybePop(context),
    );
  }
}

/// iOS-style `<` chevron icon only (no tap handler).
class PlatformBackIcon extends StatelessWidget {
  final Color? color;
  final double? size;

  const PlatformBackIcon({super.key, this.color, this.size});

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? Theme.of(context).iconTheme.color;

    return Icon(
      PlatformBackButton.backIcon,
      color: iconColor,
      size: size ?? 20,
    );
  }
}
