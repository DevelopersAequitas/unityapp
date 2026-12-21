import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_color.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// The card's QR code on a white tile, so any phone camera can read it in
/// light or dark mode. It holds the card's web address.
class CardQr extends StatelessWidget {
  final String data;
  final double size;

  const CardQr({super.key, required this.data, this.size = 200});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Semantics(
      label: 'QR code of your business card',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColor.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: QrImageView(
            data: data,
            size: size,
            backgroundColor: AppColor.white,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: AppColor.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: AppColor.black,
            ),
          ),
        ),
      ),
    );
  }
}
