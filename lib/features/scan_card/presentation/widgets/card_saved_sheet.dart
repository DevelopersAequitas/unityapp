import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/planner_sheet_frame.dart';

/// What to do next once a contact is saved.
enum CardNextStep { scanAnother, view, done }

/// "Contact Saved Successfully", with Scan Another as the main action, for
/// events where the member scans one card after another.
class CardSavedSheet {
  const CardSavedSheet._();

  static Future<CardNextStep> show(
    BuildContext context, {
    required String name,
    String? warning,
  }) async {
    final p = PlannerPalette.of(context);
    final step = await showModalBottomSheet<CardNextStep>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: p.surface,
      shape: PlannerSheetFrame.shape,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.check_circle_outline, size: 48, color: p.accent),
              const SizedBox(height: 12),
              Text(
                'Contact Saved Successfully',
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(
                  color: p.textPrimary,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                textAlign: TextAlign.center,
                style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
              ),
              if (warning != null) ...[
                const SizedBox(height: 12),
                Text(
                  warning,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(color: p.danger),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(ctx, CardNextStep.scanAnother),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.qr_code_scanner, size: 24),
                  label: Text(
                    'Scan Another',
                    style: AppTypography.bodyLarge.copyWith(
                      color: AppColor.white,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, CardNextStep.view),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: p.accent),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'View Contact',
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.accent,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: TextButton(
                  onPressed: () => Navigator.pop(ctx, CardNextStep.done),
                  child: Text(
                    'Done',
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textSecondary,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return step ?? CardNextStep.done;
  }
}
