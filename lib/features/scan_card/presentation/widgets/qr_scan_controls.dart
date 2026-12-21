import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// Under the QR frame: one line of help, then Flash and Gallery side by side.
class QrScanControls extends StatelessWidget {
  final ValueListenable<bool> torchOn;
  final VoidCallback onTorch;
  final VoidCallback onGallery;

  const QrScanControls({
    super.key,
    required this.torchOn,
    required this.onTorch,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    // The controls have little room, so text here grows to 1.3 times at most.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Point the camera at a QR code.',
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.copyWith(color: p.textPrimary),
            ),
            const SizedBox(height: 16),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: torchOn,
                    builder: (context, on, _) => _Pill(
                      icon: on
                          ? Icons.flashlight_off_outlined
                          : Icons.flashlight_on_outlined,
                      label: on ? 'Flash off' : 'Flash on',
                      onPressed: onTorch,
                    ),
                  ),
                ),
                Expanded(
                  child: _Pill(
                    icon: Icons.photo_library_outlined,
                    label: 'Gallery',
                    onPressed: onGallery,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _Pill({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          shape: const StadiumBorder(),
          side: BorderSide(color: p.border),
        ),
        icon: Icon(icon, size: 24, color: p.accent),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
        ),
      ),
    );
  }
}
