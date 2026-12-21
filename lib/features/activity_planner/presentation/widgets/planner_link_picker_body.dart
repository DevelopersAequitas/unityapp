import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../bloc/planner_link_picker_cubit.dart';
import '../utils/planner_palette.dart';

/// The list, loading, error and empty states of the link picker.
class PlannerLinkPickerBody extends StatelessWidget {
  final PlannerLinkPickerState state;
  final String emptyMessage;

  const PlannerLinkPickerBody({
    super.key,
    required this.state,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    final s = state;
    final p = PlannerPalette.of(context);
    if (s.status == PlannerLinkPickerStatus.loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (s.status == PlannerLinkPickerStatus.failure) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              s.errorMessage ?? 'Could not load.',
              style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
            ),
            TextButton(
              onPressed: () => context.read<PlannerLinkPickerCubit>().load(),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (s.options.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: p.textDisabled),
              const SizedBox(height: 12),
              Text(
                emptyMessage,
                textAlign: TextAlign.center,
                style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                child: Text(
                  'Close',
                  style: AppTypography.bodyLarge.copyWith(color: p.accent),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return ListView(
      shrinkWrap: true,
      children: [
        for (final o in s.options)
          ListTile(
            minVerticalPadding: 12,
            title: Text(
              o.label,
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
            subtitle: o.subtitle == null
                ? null
                : Text(
                    o.subtitle!,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
            onTap: () => Navigator.pop(context, o),
          ),
      ],
    );
  }
}
