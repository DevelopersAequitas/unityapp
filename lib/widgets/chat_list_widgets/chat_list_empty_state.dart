import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ChatListEmptyState extends StatelessWidget {
  const ChatListEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    const textPrimary = Color(0xFF0F172A);
    const textMuted = Color(0xFF94A3B8);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.forum_outlined, size: 56, color: textMuted),
          const SizedBox(height: 20),
          Text(
            'No connections yet',
            style: AppTypography.titleSmall.withColor(textPrimary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Connect with members from My Peers to message them.',
              style: AppTypography.bodySmall.withColor(textMuted),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
