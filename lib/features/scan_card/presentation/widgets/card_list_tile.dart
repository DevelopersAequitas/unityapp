import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/planner_side_bar_card.dart';
import '../../domain/entities/business_card_entity.dart';
import 'card_avatar.dart';

/// One card in a list: avatar, name and what they do.
class CardListTile extends StatelessWidget {
  final BusinessCardEntity card;
  final VoidCallback onTap;

  const CardListTile({super.key, required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final d = card.details;
    final detail = d.headline.isNotEmpty ? d.headline : d.phone;
    return PlannerSideBarCard(
      accent: card.isMine ? p.accent : p.textDisabled,
      onTap: onTap,
      child: Row(
        children: [
          CardAvatar(initials: d.initials),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 24, color: p.textDisabled),
        ],
      ),
    );
  }
}
