import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_field_label.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import '../../../domain/entities/planner_note_extras.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_extras_events.dart';

class PlannerNoteFilesField extends StatelessWidget {
  final PlannerNoteExtras extras;
  final bool isUploading;

  const PlannerNoteFilesField({
    super.key,
    required this.extras,
    required this.isUploading,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerNoteEditorBloc>();
    final x = extras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PlannerFieldLabel('Files'),
        for (final a in x.attachments)
          ListTile(
            contentPadding: EdgeInsets.zero,
            minTileHeight: 44,
            leading: Icon(Icons.attach_file, size: 20, color: p.textSecondary),
            title: Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
            trailing: IconButton(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              tooltip: 'Remove file',
              icon: Icon(Icons.close, size: 20, color: p.textSecondary),
              onPressed: () => bloc.add(
                PlannerNoteExtrasChanged(
                  x.copyWith(
                    attachments: x.attachments.where((e) => e != a).toList(),
                  ),
                ),
              ),
            ),
          ),
        PlannerPickerButton(
          icon: isUploading
              ? Icons.hourglass_empty
              : Icons.upload_file_outlined,
          text: isUploading ? 'Uploading' : 'Add a file',
          onTap: () async {
            if (isUploading) return;
            final file = await FilePicker.pickFile();
            final path = file?.path;
            if (path != null) bloc.add(PlannerNoteFilePicked(path));
          },
        ),
      ],
    );
  }
}
