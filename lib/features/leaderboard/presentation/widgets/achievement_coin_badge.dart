import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AchievementCoinBadge extends StatelessWidget {
  final int coins;

  const AchievementCoinBadge({
    super.key,
    required this.coins,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/coin.png',
          width: 32,
          height: 32,
        ),
        const SizedBox(width: 8),
        Text(
          coins.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},'),
          style: const TextStyle(
            color: Colors.white, // High contrast on brand blue
            fontWeight: FontWeight.w900,
            fontSize: 32,
            letterSpacing: 1,
          ),
        ),
      ],
    ).animate().fade(delay: 1.seconds).slideY(begin: 0.2, end: 0);
  }
}
