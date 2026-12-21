import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_date_picker_dialog.dart';
import '../bloc/vision_form_bloc.dart';
import '../utils/vision_form_spec.dart';

/// Renders one question of a [VisionFormSpec].
class VisionFieldInput extends StatelessWidget {
  final VisionField field;
  final String value;
  final bool showError;

  const VisionFieldInput({
    super.key,
    required this.field,
    required this.value,
    required this.showError,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<VisionFormBloc>();
    void set(String v) => bloc.add(VisionFieldChanged(field.key, v));
    final error = showError && field.required && value.trim().isEmpty
        ? 'This answer is needed'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlannerFieldLabel(field.required ? '${field.label} *' : field.label),
        _input(context, p, set, error),
      ],
    );
  }

  Widget _input(
    BuildContext context,
    PlannerPalette p,
    ValueChanged<String> set,
    String? error,
  ) {
    switch (field.type) {
      case VisionFieldType.choice:
        return PlannerChoiceChips<String>(
          options: field.options,
          isSelected: (o) => o == value,
          label: (o) => o,
          onTap: set,
        );
      case VisionFieldType.year:
        return PlannerChoiceChips<String>(
          options: [for (var i = 1; i <= 10; i++) '$i'],
          isSelected: (o) => o == value,
          label: (o) => 'Year $o',
          onTap: set,
        );
      case VisionFieldType.dateTime:
        final due = DateTime.tryParse(value)?.toLocal();
        return PlannerPickerButton(
          icon: Icons.event_outlined,
          text: due == null
              ? 'Choose a date and time'
              : '${PlannerFormatters.date(due, DateTime.now())} · ${PlannerFormatters.time(due)}',
          onTap: () => _pickDue(context, due, set),
        );
      case VisionFieldType.text:
      case VisionFieldType.multiline:
        final multi = field.type == VisionFieldType.multiline;
        return TextFormField(
          initialValue: value,
          minLines: multi ? 3 : 1,
          maxLines: multi ? 6 : 1,
          style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
          textCapitalization: TextCapitalization.sentences,
          decoration: plannerInputDecoration(p, hint: field.hint, error: error),
          onChanged: set,
        );
    }
  }

  Future<void> _pickDue(
    BuildContext context,
    DateTime? due,
    ValueChanged<String> set,
  ) async {
    final now = DateTime.now();
    final d = await AppDatePickerDialog.show(
      context,
      initialDate: due ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      title: 'Due date',
    );
    if (d == null || !context.mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(due ?? now),
    );
    if (t == null) return;
    set(
      DateTime(
        d.year,
        d.month,
        d.day,
        t.hour,
        t.minute,
      ).toUtc().toIso8601String(),
    );
  }
}
