import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_link_option.dart';
import '../bloc/planner_link_picker_cubit.dart';
import '../utils/planner_palette.dart';
import 'planner_link_picker_body.dart';

/// Bottom sheet that lists existing planner items (goals, tasks, notes ...)
/// and returns the one the member taps.
class PlannerLinkPickerSheet extends StatelessWidget {
  final String title;
  final String emptyMessage;

  const PlannerLinkPickerSheet({
    super.key,
    required this.title,
    required this.emptyMessage,
  });

  static Future<PlannerLinkOption?> show(
    BuildContext context, {
    required String title,
    required String emptyMessage,
    required PlannerLinkLoader loader,
  }) {
    return showModalBottomSheet<PlannerLinkOption>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => PlannerLinkPickerCubit(loader),
        child: PlannerLinkPickerSheet(title: title, emptyMessage: emptyMessage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final height = MediaQuery.of(context).size.height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight: height * 0.4,
        maxHeight: height * 0.7,
      ),
      child: BlocBuilder<PlannerLinkPickerCubit, PlannerLinkPickerState>(
        builder: (context, s) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  title,
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Expanded(
                child: PlannerLinkPickerBody(
                  state: s,
                  emptyMessage: emptyMessage,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
