import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_config.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../bloc/create_group_meeting_cubit.dart';
import '../group_meeting_choice_chips.dart';
import '../group_meeting_surfaces.dart';
import 'create_step_page.dart';
import 'create_title_field.dart';
import 'meeting_type_grid.dart';

/// Step 1: the type, the host's own choice, and the title.
class CreateOccasionStep extends StatelessWidget {
  final GroupMeetingDraft draft;
  final GroupMeetingConfig config;
  final CreateGroupMeetingCubit cubit;

  const CreateOccasionStep({
    super.key,
    required this.draft,
    required this.config,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final type = draft.type;
    return CreateStepPage(
      question: 'What are you planning?',
      help: 'Pick the type and give it a name.',
      children: [
        if (config.types.isNotEmpty) ...[
          MeetingTypeGrid(
            types: config.types,
            selectedKey: type?.key,
            onSelected: cubit.typeChanged,
          ),
          const SizedBox(height: 24),
        ],
        const CreateFieldLabel('Title'),
        CreateTitleField(
          title: draft.title,
          type: type,
          onChanged: cubit.titleChanged,
        ),
        const SizedBox(height: 12),
        TextFormField(
          initialValue: draft.note,
          maxLength: 1000,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          style: AppTypography.bodyLarge.copyWith(
            color: PlannerPalette.of(context).textPrimary,
          ),
          onChanged: cubit.noteChanged,
          decoration: groupMeetingInputDecoration(
            context,
            'What will you talk about? (optional)',
          ),
        ),
        if (type != null && type.options.isNotEmpty) ...[
          const SizedBox(height: 24),
          CreateFieldLabel('${type.question} (optional)'),
          GroupMeetingChoiceChips(
            options: {for (final o in type.options) o.key: o.label},
            selected: draft.hostChoice,
            onSelected: cubit.hostChoiceChanged,
          ),
        ],
      ],
    );
  }
}
