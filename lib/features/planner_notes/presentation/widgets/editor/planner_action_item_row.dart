import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_action_item_entity.dart';
import '../../bloc/planner_note_action_events.dart';
import '../../bloc/planner_note_editor_bloc.dart';

class PlannerActionItemRow extends StatelessWidget {
  final PlannerActionItemEntity item;
  final bool isCreatingTask;

  const PlannerActionItemRow({
    super.key,
    required this.item,
    required this.isCreatingTask,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerNoteEditorBloc>();
    return Row(
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: item.isDone ? 'Mark as open' : 'Mark as done',
          onPressed: () => bloc.add(PlannerActionItemToggled(item.id)),
          icon: Icon(
            item.isDone ? Icons.check_circle_outline : Icons.circle_outlined,
            size: 24,
            color: item.isDone ? p.accent : p.textDisabled,
          ),
        ),
        Expanded(
          child: TextFormField(
            key: ValueKey(item.id),
            initialValue: item.text,
            style: AppTypography.bodyMedium.copyWith(
              color: item.isDone ? p.textDisabled : p.textPrimary,
              decoration: item.isDone ? TextDecoration.lineThrough : null,
            ),
            decoration: InputDecoration(
              hintText: 'Action item',
              border: InputBorder.none,
              hintStyle: AppTypography.bodyMedium.copyWith(
                color: p.textDisabled,
              ),
            ),
            onChanged: (v) =>
                bloc.add(PlannerActionItemTextChanged(item.id, v)),
          ),
        ),
        _trailing(context, p, bloc),
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: 'Remove item',
          onPressed: () => bloc.add(PlannerActionItemRemoved(item.id)),
          icon: Icon(Icons.close, size: 20, color: p.textSecondary),
        ),
      ],
    );
  }

  Widget _trailing(
    BuildContext context,
    PlannerPalette p,
    PlannerNoteEditorBloc bloc,
  ) {
    if (isCreatingTask) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (item.taskId != null) {
      return Text(
        'Task linked',
        style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
      );
    }
    if (!item.isSaved || item.isDone) return const SizedBox.shrink();
    return TextButton(
      onPressed: () => bloc.add(PlannerActionItemTaskRequested(item.id)),
      style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
      child: Text(
        'Create task',
        style: AppTypography.bodySmall.copyWith(color: p.accent),
      ),
    );
  }
}
