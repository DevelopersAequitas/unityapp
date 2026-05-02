import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class CoinHistoryListItem extends StatelessWidget {
  final CoinHistory history;

  const CoinHistoryListItem({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    final isCredit = history.type == 'credit';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isCredit ? Colors.green : Colors.red).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit ? Icons.add : Icons.remove,
              color: isCredit ? Colors.green : Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  history.title,
                  style: AppTypography.listTitle,
                ),
                if (history.description.isNotEmpty)
                  Text(
                    history.description,
                    style: AppTypography.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMM dd, yyyy • hh:mm a').format(history.createdAt),
                  style: AppTypography.captionSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            children: [
              Image.asset(
                'assets/coin.png',
                width: 14,
                height: 14,
              ),
              const SizedBox(width: 4),
              Text(
                '${isCredit ? '+' : '-'}${history.coins}',
                style: TextStyle(
                  color: isCredit ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
