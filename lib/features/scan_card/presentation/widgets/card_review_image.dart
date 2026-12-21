import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// The photo of the card at the top of the review, so the member can compare
/// it with what was read. Tap to see it full size; Retake takes another.
class CardReviewImage extends StatelessWidget {
  final String path;
  final VoidCallback onRetake;

  const CardReviewImage({
    super.key,
    required this.path,
    required this.onRetake,
  });

  void _preview(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: AppColor.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                maxScale: 5,
                child: Image.file(File(path), fit: BoxFit.contain),
              ),
            ),
            SafeArea(
              child: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close, size: 28, color: AppColor.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Business card photo. Tap to see it full size.',
          child: GestureDetector(
            onTap: () => _preview(context),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 200,
                width: double.infinity,
                color: p.subtle,
                child: Image.file(
                  File(path),
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.broken_image_outlined,
                    size: 48,
                    color: p.textDisabled,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Two actions that drop to a second line on a narrow screen or large text.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => _preview(context),
              icon: Icon(Icons.zoom_in, size: 24, color: p.accent),
              label: Text(
                'View full size',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
            ),
            TextButton.icon(
              onPressed: onRetake,
              icon: Icon(Icons.camera_alt_outlined, size: 24, color: p.accent),
              label: Text(
                'Retake',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
