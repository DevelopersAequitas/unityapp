import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../domain/entities/raised_hand_entity.dart';

class RaisedHandRequestCard extends StatelessWidget {
  const RaisedHandRequestCard({
    super.key,
    required this.hand,
    required this.isProcessing,
    required this.onApprove,
    required this.onDecline,
  });

  final RaisedHandEntity hand;
  final bool isProcessing;
  final VoidCallback onApprove;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: scheme.surfaceContainerHighest,
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 24,
          backgroundImage: hand.photoUrl == null
              ? null
              : NetworkImage(hand.photoUrl!),
          child: hand.photoUrl == null
              ? Text(hand.displayName.characters.first.toUpperCase())
              : null,
        ),
        contentPadding: const EdgeInsets.only(left: 12, right: 4),
        title: Text('${hand.displayName} wants to speak'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Decline',
              color: AppColor.primaryPink,
              onPressed: isProcessing ? null : onDecline,
              icon: const Icon(Icons.close_outlined),
            ),
            IconButton(
              tooltip: 'Approve',
              color: AppColor.success,
              onPressed: isProcessing ? null : onApprove,
              icon: const Icon(Icons.check_outlined),
            ),
          ],
        ),
      ),
    );
  }
}
