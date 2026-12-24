import 'package:flutter/material.dart';
import '../../discussion_colors.dart';

class HistoryEmpty extends StatelessWidget {
  const HistoryEmpty({super.key});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: DiscussionColors.of(context).panel,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Icon(
            Icons.forum_outlined,
            size: 24,
            color: DiscussionColors.of(context).muted,
          ),
          const SizedBox(height: 8),
          const Text(
            'No GDs yet',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          const Text(
            'The ones you join will show here.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
