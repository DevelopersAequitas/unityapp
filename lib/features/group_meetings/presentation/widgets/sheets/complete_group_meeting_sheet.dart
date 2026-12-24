import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../../core/utils/app_image_picker_helper.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../group_meeting_surfaces.dart';
import 'group_meeting_sheet.dart';

/// Who came, with an optional note and photo.
class CompleteGroupMeetingSheet extends StatefulWidget {
  final GroupMeetingEntity meeting;

  const CompleteGroupMeetingSheet._({required this.meeting});

  static Future<GroupMeetingOutcome?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
  ) => GroupMeetingSheet.show<GroupMeetingOutcome>(
    context,
    CompleteGroupMeetingSheet._(meeting: meeting),
  );

  @override
  State<CompleteGroupMeetingSheet> createState() =>
      _CompleteGroupMeetingSheetState();
}

class _CompleteGroupMeetingSheetState extends State<CompleteGroupMeetingSheet> {
  final TextEditingController _note = TextEditingController();
  late final Set<String> _attended = widget.meeting.accepted
      .map((g) => g.peer.id)
      .toSet();
  File? _photo;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await AppImagePickerHelper.pickMeetingPhoto(context);
    if (picked != null && mounted) setState(() => _photo = File(picked.path));
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return GroupMeetingSheet(
      title: 'Who came to the group meeting?',
      children: [
        for (final guest in widget.meeting.accepted)
          GroupMeetingOption(
            label: guest.peer.name,
            selected: _attended.contains(guest.peer.id),
            multiple: true,
            onTap: () => setState(() {
              if (!_attended.remove(guest.peer.id)) {
                _attended.add(guest.peer.id);
              }
            }),
          ),
        const SizedBox(height: 4),
        TextField(
          controller: _note,
          maxLines: 3,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: groupMeetingInputDecoration(
            context,
            'What did you talk about? (optional)',
          ),
        ),
        const SizedBox(height: 12),
        if (_photo != null)
          Stack(
            alignment: Alignment.topRight,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  _photo!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Remove photo',
                onPressed: () => setState(() => _photo = null),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: _pickPhoto,
            style: OutlinedButton.styleFrom(foregroundColor: p.textPrimary),
            icon: const Icon(Icons.add_a_photo_outlined, size: 20),
            label: const Text('Add a photo (optional)'),
          ),
        const SizedBox(height: 16),
        PrimaryPillButton(
          label: 'Save',
          showArrow: false,
          onPressed: _attended.isEmpty
              ? null
              : () => Navigator.pop(
                  context,
                  GroupMeetingOutcome(
                    attendedIds: _attended.toList(),
                    note: _note.text,
                    photo: _photo,
                  ),
                ),
        ),
      ],
    );
  }
}
