import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// The shared layout of a step: one question, one line of help, the fields.
class CreateStepPage extends StatelessWidget {
  final String question;
  final String help;
  final List<Widget> children;

  const CreateStepPage({
    super.key,
    required this.question,
    required this.help,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Semantics(
          header: true,
          child: Text(
            question,
            style: AppTypography.titleLarge.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          help,
          style: AppTypography.bodyMedium.copyWith(color: p.textSecondary),
        ),
        const SizedBox(height: 24),
        ...children,
      ],
    );
  }
}

/// A small heading above a field.
class CreateFieldLabel extends StatelessWidget {
  final String text;

  const CreateFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: AppTypography.bodyLarge.copyWith(
        color: PlannerPalette.of(context).textPrimary,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
