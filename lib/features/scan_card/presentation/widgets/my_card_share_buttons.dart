import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/business_card_entity.dart';
import '../utils/card_image_capture.dart';
import '../utils/my_card_share.dart';

/// Share the QR code, or share the card. Each works on its own.
class MyCardShareButtons extends StatelessWidget {
  final BusinessCardEntity card;
  final CardImageController cardPicture;
  final CardImageController qrPicture;
  final bool isBusy;

  const MyCardShareButtons({
    super.key,
    required this.card,
    required this.cardPicture,
    required this.qrPicture,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: isBusy ? null : () => MyCardShare.qr(card, qrPicture),
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                side: BorderSide(color: p.accent),
              ),
              icon: Icon(Icons.qr_code_2, size: 24, color: p.accent),
              label: Text(
                'Share QR',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              onPressed: isBusy
                  ? null
                  : () => MyCardShare.card(card, cardPicture),
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.share, size: 24, color: AppColor.white),
              label: Text(
                'Share card',
                style: AppTypography.bodyLarge.copyWith(color: AppColor.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
