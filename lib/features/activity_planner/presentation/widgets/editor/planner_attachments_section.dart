import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:file_picker/file_picker.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../utils/planner_palette.dart';
import 'planner_details_scope.dart';
import 'planner_field_label.dart';
import 'planner_picker_button.dart';

/// Files such as a quote PDF, uploaded as soon as they are chosen.
class PlannerAttachmentsSection extends StatelessWidget {
  const PlannerAttachmentsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final uploading = context.select<PlannerTaskEditorBloc, bool>(
      (b) => b.state.isUploading,
    );
    return PlannerDetailsScope(
      changed: (a, b) => a.attachments != b.attachments,
      builder: (context, d, update) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PlannerFieldLabel('Attachments'),
          for (final a in d.attachments)
            Row(
              children: [
                Icon(Icons.attach_file, size: 20, color: p.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: 'Remove attachment',
                  icon: Icon(Icons.close, size: 20, color: p.textSecondary),
                  onPressed: () => update(
                    d.copyWith(
                      attachments: d.attachments.where((x) => x != a).toList(),
                    ),
                  ),
                ),
              ],
            ),
          PlannerPickerButton(
            icon: uploading
                ? Icons.hourglass_empty
                : Icons.upload_file_outlined,
            text: uploading ? 'Uploading' : 'Add a file',
            onTap: () async {
              if (uploading) return;
              final bloc = context.read<PlannerTaskEditorBloc>();
              final file = await FilePicker.pickFile();
              final path = file?.path;
              if (path != null) bloc.add(PlannerEditorAttachmentPicked(path));
            },
          ),
        ],
      ),
    );
  }
}
