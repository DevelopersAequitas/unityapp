import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_formatters.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/business_card_entity.dart';

enum CardDuplicateChoice { keepBoth, replace }

/// Tells the member the card looks like one they already saved, and lets them
/// keep both, replace the saved one, or cancel (the dialog returns null).
class CardDuplicateDialog {
  const CardDuplicateDialog._();

  static Future<CardDuplicateChoice?> show(
    BuildContext context,
    BusinessCardEntity existing,
  ) {
    final p = PlannerPalette.of(context);
    final d = existing.details;
    final saved = existing.savedAt == null
        ? ''
        : ' on ${PlannerFormatters.date(existing.savedAt!, DateTime.now())}';
    return showDialog<CardDuplicateChoice>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Already in your cards'),
        content: Text(
          '${d.name}${d.headline.isEmpty ? '' : ', ${d.headline}'} looks like '
          'a card you saved$saved. Replace the saved card with this one, or '
          'keep both?',
        ),
        actionsOverflowButtonSpacing: 4,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, CardDuplicateChoice.keepBoth),
            child: Text(
              'Keep both',
              style: AppTypography.bodyLarge.copyWith(color: p.accent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, CardDuplicateChoice.replace),
            child: Text(
              'Replace',
              style: AppTypography.bodyLarge.copyWith(color: p.accent),
            ),
          ),
        ],
      ),
    );
  }
}
