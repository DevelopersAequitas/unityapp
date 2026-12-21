import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/business_card_entity.dart';
import '../utils/peers_global_card.dart';
import 'business_card_view.dart';

/// One of the member's cards as the card itself. Tap to show its QR code.
class MyCardEntry extends StatelessWidget {
  final BusinessCardEntity card;
  final VoidCallback onTap;

  const MyCardEntry({super.key, required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              PeersGlobalCard.isPeers(card) ? 'Peers Global card' : 'My card',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ),
          Semantics(
            button: true,
            label: 'Show QR code for ${card.details.name}',
            child: GestureDetector(
              onTap: onTap,
              child: BusinessCardView(
                details: card.details,
                qrData: card.shareUrl,
                qrCode: PeersGlobalCard.codeOf(card),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
