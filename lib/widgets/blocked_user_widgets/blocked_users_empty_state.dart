import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class BlockedUsersEmptyState extends StatelessWidget {
  const BlockedUsersEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.block_outlined, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No blocked users',
            style: AppTypography.bodyLarge.withColor(Colors.grey),
          ),
        ],
      ),
    );
  }
}
