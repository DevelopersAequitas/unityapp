import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../utils/card_camera.dart';
import 'card_scan_button.dart';

/// The live camera picture, filling the screen without being stretched.
class CardCameraPreview extends StatelessWidget {
  final CardCamera camera;

  const CardCameraPreview({required this.camera});

  @override
  Widget build(BuildContext context) {
    final size = camera.previewSize;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: camera.preview(),
        ),
      ),
    );
  }
}

class CardCameraProblem extends StatelessWidget {
  final String text;
  final String primary;
  final VoidCallback onPrimary;
  final VoidCallback onGallery;

  const CardCameraProblem({
    required this.text,
    required this.primary,
    required this.onPrimary,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.copyWith(color: p.textPrimary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(onPressed: onPrimary, child: Text(primary)),
            ),
            const SizedBox(height: 8),
            CardScanButton(
              color: p.accent,
              icon: Icons.photo_library_outlined,
              label: 'Choose photo',
              onPressed: onGallery,
            ),
          ],
        ),
      ),
    );
  }
}
