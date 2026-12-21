import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/pg_genie_status_banner.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../bloc/card_read_cubit.dart';
import '../utils/card_read_failure.dart';

/// Over the scanner while a photo is read, or when it could not be. While
/// reading it shows the cropped photo and the same animated PG Genie banner
/// used everywhere else in the app. On a problem it says what happened and
/// what to do, and the photo is kept so Try again does not need a new one.
class CardScanOverlay extends StatelessWidget {
  final CardReadState state;

  /// The photo being read, shown above the message.
  final String? imagePath;
  final VoidCallback onTryAgain;
  final VoidCallback onRetake;
  final VoidCallback onTypeIn;

  const CardScanOverlay({
    super.key,
    required this.state,
    required this.imagePath,
    required this.onTryAgain,
    required this.onRetake,
    required this.onTypeIn,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == CardReadStatus.idle) return const SizedBox.shrink();
    final p = PlannerPalette.of(context);
    final reading = state.status == CardReadStatus.reading;
    final failed = state.status == CardReadStatus.failed;
    final failure = state.failure ?? CardReadFailure.other;
    return ColoredBox(
      color: p.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (imagePath != null) _Photo(path: imagePath!),
              const SizedBox(height: 24),
              if (reading)
                const PgGenieStatusBanner(
                  message: 'PG Genie is reading your card...',
                )
              else ...[
                Text(
                  failed
                      ? failure.title
                      : 'We could not find a business card in this photo',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleMedium.copyWith(
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  failed
                      ? '${failure.help} The photo is kept, so you do not '
                            'need to take it again.'
                      : 'Use more light, hold the phone steady, and let the '
                            'card fill the frame.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                if (failed && failure != CardReadFailure.unavailable) ...[
                  _Button(label: 'Try again', onTap: onTryAgain, filled: true),
                  const SizedBox(height: 8),
                  _Button(label: 'Retake photo', onTap: onRetake),
                ] else
                  _Button(label: 'Retake photo', onTap: onRetake, filled: true),
                SizedBox(
                  height: 48,
                  child: TextButton(
                    onPressed: onTypeIn,
                    child: Text(
                      'Type the details in',
                      style: AppTypography.bodyLarge.copyWith(color: p.accent),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final String path;

  const _Photo({required this.path});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxHeight: 220, maxWidth: 360),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border),
          boxShadow: [
            BoxShadow(
              color: AppColor.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.file(
            File(path),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => SizedBox(
              height: 120,
              child: Icon(
                Icons.broken_image_outlined,
                size: 40,
                color: p.textDisabled,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool filled;

  const _Button({
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final text = AppTypography.titleSmall.copyWith(
      color: filled ? AppColor.white : p.accent,
    );
    return SizedBox(
      height: 48,
      child: filled
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                shape: const StadiumBorder(),
              ),
              child: Text(label, style: text),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.accent),
                shape: const StadiumBorder(),
              ),
              child: Text(label, style: text),
            ),
    );
  }
}
