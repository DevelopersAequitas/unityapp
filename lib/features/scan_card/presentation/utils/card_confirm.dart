import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// Asks before a card is deleted. True means go ahead.
class CardConfirm {
  const CardConfirm._();

  static Future<bool> delete(
    BuildContext context, {
    required String body,
  }) async {
    final p = PlannerPalette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this card?'),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: AppTypography.bodyLarge.copyWith(color: p.danger),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }
}
