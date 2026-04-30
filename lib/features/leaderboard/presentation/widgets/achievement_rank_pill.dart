import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AchievementRankPill extends StatelessWidget {
  final int rank;
  final Color rankColor;

  const AchievementRankPill({
    super.key,
    required this.rank,
    required this.rankColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Rotated Diamond
        Transform.rotate(
          angle: 0.785398, // 45 degrees
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.transparent,
              border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.5), width: 1.5),
            ),
          ),
        ),
        
        // Inner Content
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.workspace_premium, // Wreath-like icon
                  color: Color(0xFFFFD700),
                  size: 80,
                ),
                Positioned(
                  top: 25,
                  child: Text(
                    '${rank}${rank == 1 ? 'st' : (rank == 2 ? 'nd' : 'rd')}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ).animate().scale(duration: 800.ms, curve: Curves.elasticOut);
  }
}
