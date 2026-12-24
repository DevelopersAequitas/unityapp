import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/app_image_picker_helper.dart';
import '../../../../core/widgets/primary_pill_button.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../utils/group_meeting_format.dart';
import 'table_form_fields.dart';
import 'table_surfaces.dart';

/// Picks the final time. Returns its ID.
class ConfirmTableSheet extends StatefulWidget {
  final GroupMeetingEntity table;

  const ConfirmTableSheet._({required this.table});

  static Future<String?> show(BuildContext context, GroupMeetingEntity table) =>
      TableSheet.show<String>(context, ConfirmTableSheet._(table: table));

  @override
  State<ConfirmTableSheet> createState() => _ConfirmTableSheetState();
}

class _ConfirmTableSheetState extends State<ConfirmTableSheet> {
  late GroupMeetingTimeEntity _time = widget.table.upcomingTimes.reduce(
    (a, b) => b.availableUserIds.length > a.availableUserIds.length ? b : a,
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final accepted = widget.table.accepted;
    final cannot = accepted
        .where((g) => !_time.availableUserIds.contains(g.peer.id))
        .map((g) => g.peer.name)
        .toList();
    final waiting = widget.table
        .withStatus(GroupMeetingGuestStatus.pending)
        .length;
    final hint = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return TableSheet(
      title: 'Confirm the table',
      children: [
        for (final time in widget.table.upcomingTimes)
          TableOption(
            label: GroupMeetingFormat.dateTime(time.startsAt),
            hint:
                '${time.availableUserIds.length} of ${accepted.length} guests can come',
            selected: time.id == _time.id,
            onTap: () => setState(() => _time = time),
          ),
        if (cannot.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              "${cannot.join(', ')} can't make this time.",
              style: hint,
            ),
          ),
        if (waiting > 0)
          Text(
            waiting == 1
                ? 'One invitation without a reply will close.'
                : '$waiting invitations without a reply will close.',
            style: hint,
          ),
        const SizedBox(height: 16),
        PrimaryPillButton(
          label: 'Confirm table',
          showArrow: false,
          onPressed: () => Navigator.pop(context, _time.id),
        ),
      ],
    );
  }
}

const String _askAgainHint =
    'Guests who accepted will be asked to accept again.';

class EditTimesSheet extends StatefulWidget {
  final List<DateTime> times;
  final GroupMeetingConfig config;

  const EditTimesSheet._({required this.times, required this.config});

  static Future<List<DateTime>?> show(
    BuildContext context,
    GroupMeetingEntity table,
    GroupMeetingConfig config,
  ) => TableSheet.show<List<DateTime>>(
    context,
    EditTimesSheet._(
      times: table.upcomingTimes.map((t) => t.startsAt).toList(),
      config: config,
    ),
  );

  @override
  State<EditTimesSheet> createState() => _EditTimesSheetState();
}

class _EditTimesSheetState extends State<EditTimesSheet> {
  late List<DateTime> _times = widget.times;

  @override
  Widget build(BuildContext context) => TableSheet(
    title: 'Change the time',
    children: [
      TableTimesField(
        times: _times,
        config: widget.config,
        onChanged: (times) => setState(() => _times = times),
      ),
      const SizedBox(height: 8),
      Text(
        _askAgainHint,
        style: AppTypography.bodySmall.copyWith(
          color: PlannerPalette.of(context).textSecondary,
        ),
      ),
      const SizedBox(height: 16),
      PrimaryPillButton(
        label: 'Save',
        showArrow: false,
        onPressed: _times.isEmpty ? null : () => Navigator.pop(context, _times),
      ),
    ],
  );
}

class EditBillingSheet extends StatefulWidget {
  final GroupMeetingEntity table;
  final GroupMeetingConfig config;

  const EditBillingSheet._({required this.table, required this.config});

  static Future<GroupMeetingChanges?> show(
    BuildContext context,
    GroupMeetingEntity table,
    GroupMeetingConfig config,
  ) => TableSheet.show<GroupMeetingChanges>(
    context,
    EditBillingSheet._(table: table, config: config),
  );

  @override
  State<EditBillingSheet> createState() => _EditBillingSheetState();
}

class _EditBillingSheetState extends State<EditBillingSheet> {
  late GroupMeetingBilling _billing = widget.table.billing;
  late List<String> _sponsorIds = widget.table.guests
      .where(
        (g) =>
            g.status.holdsSeat &&
            g.isSponsor &&
            g.sponsorStatus != GroupMeetingSponsorStatus.refused,
      )
      .map((g) => g.peer.id)
      .toList();

  @override
  Widget build(BuildContext context) {
    final ready =
        widget.config.billingModes.contains(_billing) &&
        (_billing != GroupMeetingBilling.members || _sponsorIds.isNotEmpty);
    return TableSheet(
      title: 'Change who pays',
      children: [
        TableBillingField(
          billing: _billing,
          sponsorIds: _sponsorIds,
          options: widget.config.billingModes,
          guests: widget.table.guests
              .where((g) => g.status.holdsSeat)
              .map((g) => g.peer)
              .toList(),
          onChanged: (billing, sponsorIds) => setState(() {
            _billing = billing;
            _sponsorIds = sponsorIds;
          }),
        ),
        Text(
          _askAgainHint,
          style: AppTypography.bodySmall.copyWith(
            color: PlannerPalette.of(context).textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        PrimaryPillButton(
          label: 'Save',
          showArrow: false,
          onPressed: ready
              ? () => Navigator.pop(
                  context,
                  GroupMeetingChanges(
                    billing: _billing,
                    sponsorIds: _sponsorIds,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}

/// Who came, with an optional note and photo.
class CompleteTableSheet extends StatefulWidget {
  final GroupMeetingEntity table;

  const CompleteTableSheet._({required this.table});

  static Future<GroupMeetingOutcome?> show(
    BuildContext context,
    GroupMeetingEntity table,
  ) => TableSheet.show<GroupMeetingOutcome>(
    context,
    CompleteTableSheet._(table: table),
  );

  @override
  State<CompleteTableSheet> createState() => _CompleteTableSheetState();
}

class _CompleteTableSheetState extends State<CompleteTableSheet> {
  final TextEditingController _note = TextEditingController();
  late final Set<String> _attended = widget.table.accepted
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
    return TableSheet(
      title: 'Who came to the table?',
      children: [
        for (final guest in widget.table.accepted)
          TableOption(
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
          decoration: tableInputDecoration(
            context,
            'What did you talk about? (optional)',
          ),
        ),
        const SizedBox(height: 10),
        if (_photo != null)
          Stack(
            alignment: Alignment.topRight,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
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
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          )
        else
          OutlinedButton.icon(
            onPressed: _pickPhoto,
            style: OutlinedButton.styleFrom(foregroundColor: p.textPrimary),
            icon: const Icon(Icons.add_a_photo_outlined, size: 18),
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

/// A yes or no question before a step that cannot be undone.
Future<bool> confirmTableStep(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Go back'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: PlannerPalette.of(context).danger,
          ),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed == true;
}
