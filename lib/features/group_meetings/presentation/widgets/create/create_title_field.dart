import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_type_entity.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_choice_chips.dart';
import '../group_meeting_surfaces.dart';

/// The title, with ideas that match the type while it is empty.
class CreateTitleField extends StatefulWidget {
  final String title;
  final GroupMeetingType? type;
  final ValueChanged<String> onChanged;

  const CreateTitleField({
    super.key,
    required this.title,
    required this.type,
    required this.onChanged,
  });

  @override
  State<CreateTitleField> createState() => _CreateTitleFieldState();
}

class _CreateTitleFieldState extends State<CreateTitleField> {
  late final TextEditingController _title = TextEditingController(
    text: widget.title,
  );

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _useIdea(String idea) {
    _title.text = idea;
    widget.onChanged(idea);
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _title,
          maxLength: 120,
          textCapitalization: TextCapitalization.sentences,
          style: AppTypography.bodyLarge.copyWith(
            color: PlannerPalette.of(context).textPrimary,
          ),
          onChanged: widget.onChanged,
          decoration: groupMeetingInputDecoration(
            context,
            'Name your group meeting',
          ),
        ),
        if (type != null && widget.title.trim().isEmpty) ...[
          const SizedBox(height: 12),
          GroupMeetingChoiceChips(
            options: {
              for (final idea in GroupMeetingFormat.titleIdeas(type))
                idea: idea,
            },
            selected: null,
            onSelected: _useIdea,
          ),
        ],
      ],
    );
  }
}
