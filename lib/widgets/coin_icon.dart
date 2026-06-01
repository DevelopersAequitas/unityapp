import 'package:flutter/material.dart';

/// A reusable coin icon widget to ensure UI consistency.
class CoinIcon extends StatelessWidget {
  final double size;

  const CoinIcon({
    super.key,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/coin.png',
        fit: BoxFit.contain,
      ),
    );
  }
}
