import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/card_camera_cubit.dart';
import 'card_scan_button.dart';

/// Under the camera frame: the instruction, and Flash, the large Capture button
/// and Gallery, each with a word as well as an icon.
class CardScanControls extends StatelessWidget {
  final VoidCallback onCapture;
  final VoidCallback onGallery;

  const CardScanControls({
    super.key,
    required this.onCapture,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    final camera = context.read<CardCameraCubit>();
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
              'Place the business card inside the frame.',
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.copyWith(color: p.textPrimary),
            ),
            const SizedBox(height: 16),
            BlocBuilder<CardCameraCubit, CardCameraState>(
              builder: (context, s) => Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: CardScanButton(
                      color: p.accent,
                      icon: s.torchOn
                          ? Icons.flashlight_off_outlined
                          : Icons.flashlight_on_outlined,
                      label: s.torchOn ? 'Flash off' : 'Flash on',
                      onPressed: s.status == CardCameraStatus.ready
                          ? camera.toggleTorch
                          : null,
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Capture the business card',
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: FilledButton(
                        onPressed:
                            s.status == CardCameraStatus.ready && !s.isBusy
                            ? onCapture
                            : null,
                        style: FilledButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: EdgeInsets.zero,
                          elevation: 4,
                          backgroundColor: p.accent,
                          foregroundColor: AppColor.white,
                          disabledBackgroundColor: p.accent.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        child: s.isBusy
                            ? const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: AppColor.white,
                                ),
                              )
                            : const Icon(Icons.camera_alt, size: 32),
                      ),
                    ),
                  ),
                  Expanded(
                    child: CardScanButton(
                      color: p.accent,
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onPressed: onGallery,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Capture',
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
