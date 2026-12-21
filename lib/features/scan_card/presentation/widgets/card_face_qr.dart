import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

/// A small QR code printed on the card, with the invite code under it when
/// there is one. Laid out on the card's own 350 x 200 sheet.
class CardFaceQr extends StatelessWidget {
  static const double size = 52;

  final String data;
  final String code;

  const CardFaceQr({super.key, required this.data, this.code = ''});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColor.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: QrImageView(
              data: data,
              size: size,
              padding: EdgeInsets.zero,
              backgroundColor: AppColor.white,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
        ),
        if (code.isNotEmpty) ...[
          const SizedBox(height: 3),
          SizedBox(
            width: size + 6,
            child: Text(
              code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTypography.labelSmall.copyWith(
                color: AppColor.white.withValues(alpha: 0.9),
                fontSize: 7,
                letterSpacing: 0.6,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
