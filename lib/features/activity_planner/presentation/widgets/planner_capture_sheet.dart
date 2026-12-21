import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_capture_cubit.dart';
import '../capture/planner_capture_models.dart';
import '../utils/planner_palette.dart';
import 'planner_capture_review.dart';
import 'planner_primary_button.dart';
import 'planner_sheet_frame.dart';

/// Quick capture: type a thought, see what it was understood as, save.
/// Pops with the outcome, or null when it was dismissed.
class PlannerCaptureSheet extends StatelessWidget {
  final PlannerCaptureType? start;

  /// Text already typed in the dock, so the member does not type it twice.
  final String initialText;

  /// What the member already set with the quick options.
  final PlannerCaptureOptions options;

  const PlannerCaptureSheet({
    super.key,
    this.start,
    this.initialText = '',
    this.options = PlannerCaptureOptions.none,
  });

  static Future<PlannerCaptureOutcome?> show(
    BuildContext context, {
    PlannerCaptureType? start,
    String initialText = '',
    PlannerCaptureOptions options = PlannerCaptureOptions.none,
  }) {
    final p = PlannerPalette.of(context);
    return showModalBottomSheet<PlannerCaptureOutcome>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: p.surface,
      shape: PlannerSheetFrame.shape,
      builder: (_) => PlannerCaptureSheet(
        start: start,
        initialText: initialText,
        options: options,
      ),
    );
  }

  static String _label(PlannerCaptureState s) => switch (s.type) {
    PlannerCaptureType.task => 'Save task',
    PlannerCaptureType.note => 'Save note',
    PlannerCaptureType.reminder => 'Set reminder',
    PlannerCaptureType.goal => 'Continue to goal',
    PlannerCaptureType.milestone => 'Continue to milestone',
  };

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final deps = context.read<AppDependencies>().planner;
    return BlocProvider(
      create: (_) =>
          PlannerCaptureCubit(
              createTask: deps.createTask,
              createNote: deps.notes.createNote,
              start: start,
            )
            ..seed(options)
            ..textChanged(initialText),
      child: BlocConsumer<PlannerCaptureCubit, PlannerCaptureState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, s) {
          if (s.status == PlannerCaptureStatus.done) {
            Navigator.pop(context, s.outcome);
          }
        },
        builder: (context, s) => Padding(
          padding: const EdgeInsets.only(top: 24),
          child: PlannerSheetFrame(
            title: 'Quick capture',
            icon: Icons.bolt_outlined,
            children: [
              TextFormField(
                initialValue: initialText,
                autofocus: true,
                minLines: 2,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
                onChanged: context.read<PlannerCaptureCubit>().textChanged,
                decoration: InputDecoration(
                  hintText: 'Send the proposal Friday at 3pm',
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: p.textDisabled,
                  ),
                  filled: true,
                  fillColor: p.subtle,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const PlannerCaptureReview(),
              if (s.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  s.error!,
                  style: AppTypography.bodySmall.copyWith(color: p.danger),
                ),
              ],
              const SizedBox(height: 16),
              PlannerPrimaryButton(
                label: _label(s),
                isLoading: s.status == PlannerCaptureStatus.saving,
                onPressed: s.canSave
                    ? context.read<PlannerCaptureCubit>().submit
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
