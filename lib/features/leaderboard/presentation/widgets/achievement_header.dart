import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AchievementHeader extends StatelessWidget {
  const AchievementHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Text(
          'Congratulation!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFFFFD700), // Gold
            fontSize: 34,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            shadows: [
              Shadow(
                color: Colors.black26,
                offset: Offset(0, 2),
                blurRadius: 4,
              ),
            ],
          ),
        ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack).fadeIn(),
      ],
    );
  }
}
