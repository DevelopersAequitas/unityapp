import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../../domain/entities/group_meeting_params.dart';
import '../utils/group_meeting_format.dart';
import 'table_surfaces.dart';

/// 2, 3, 4 or a typed number of guests, inside the admin's limits.
class TableSeatsField extends StatefulWidget {
  final int seats;
  final GroupMeetingConfig config;

  /// 0 while the custom field is empty.
  final ValueChanged<int> onChanged;

  const TableSeatsField({
    super.key,
    required this.seats,
    required this.config,
    required this.onChanged,
  });

  @override
  State<TableSeatsField> createState() => _TableSeatsFieldState();
}

class _TableSeatsFieldState extends State<TableSeatsField> {
  late final List<int> _presets = const [
    2,
    3,
    4,
  ].where(widget.config.allowsSeats).toList();
  late bool _isCustom = !_presets.contains(widget.seats);
  late final TextEditingController _number = TextEditingController(
    text: '${widget.seats}',
  );

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _choosePreset(int seats) {
    setState(() => _isCustom = false);
    widget.onChanged(seats);
  }

  /// Starts from the current number, selected so that typing replaces it.
  void _openCustom() {
    if (_isCustom) return;
    final text = '${widget.seats}';
    _number.value = TextEditingValue(
      text: text,
      selection: TextSelection(baseOffset: 0, extentOffset: text.length),
    );
    setState(() => _isCustom = true);
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    return Column(
      children: [
        Row(
          children: [
            for (final preset in _presets) ...[
              Expanded(
                child: _SeatChip(
                  label: '$preset',
                  selected: !_isCustom && widget.seats == preset,
                  onTap: () => _choosePreset(preset),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              flex: 2,
              child: _SeatChip(
                label: 'Custom',
                selected: _isCustom,
                onTap: _openCustom,
              ),
            ),
          ],
        ),
        if (_isCustom) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _number,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
            decoration: tableInputDecoration(context, 'Number of guests')
                .copyWith(
                  helperText:
                      'From ${config.minGuests} to ${config.maxGuests} guests',
                  errorText: config.allowsSeats(widget.seats)
                      ? null
                      : config.seatsMessage,
                ),
          ),
        ],
      ],
    );
  }
}

class _SeatChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SeatChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected ? AppColor.brandGradient : null,
            color: selected ? null : p.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColor.transparent : p.border,
            ),
          ),
          child: Text(
            label,
            style: AppTypography.bodyMedium.copyWith(
              color: selected ? AppColor.white : p.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Who pays, and the sponsors among [guests] when members do.
class TableBillingField extends StatelessWidget {
  final GroupMeetingBilling billing;
  final List<String> sponsorIds;
  final List<GroupMeetingPeerEntity> guests;
  final List<GroupMeetingBilling> options;
  final void Function(GroupMeetingBilling billing, List<String> sponsorIds)
  onChanged;

  const TableBillingField({
    super.key,
    required this.billing,
    required this.sponsorIds,
    required this.guests,
    required this.options,
    required this.onChanged,
  });

  void _toggle(String id) => onChanged(
    billing,
    sponsorIds.contains(id)
        ? sponsorIds.where((s) => s != id).toList()
        : [...sponsorIds, id],
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final option in options)
          TableOption(
            label: GroupMeetingFormat.billing(option),
            hint: GroupMeetingFormat.billingHint(option),
            selected: option == billing,
            onTap: () => onChanged(option, const []),
          ),
        if (billing == GroupMeetingBilling.members) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              guests.isEmpty
                  ? 'Select your Peers first, then choose who sponsors.'
                  : 'Who will you ask to sponsor?',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ),
          for (final guest in guests)
            TableOption(
              label: guest.name,
              selected: sponsorIds.contains(guest.id),
              multiple: true,
              onTap: () => _toggle(guest.id),
            ),
        ],
      ],
    );
  }
}

/// The times to offer the guests.
class TableTimesField extends StatelessWidget {
  final List<DateTime> times;
  final GroupMeetingConfig config;
  final ValueChanged<List<DateTime>> onChanged;

  const TableTimesField({
    super.key,
    required this.times,
    required this.config,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context, [DateTime? current]) async {
    final now = DateTime.now();
    final start = current != null && current.isAfter(now)
        ? current
        : (times.isEmpty ? now.add(const Duration(days: 1)) : times.last);
    final last = now.add(Duration(days: config.maxDaysAhead));
    final initial = start.isBefore(now)
        ? now
        : (start.isAfter(last) ? last : start);
    final day = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: last,
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null && times.isEmpty
          ? const TimeOfDay(hour: 13, minute: 0)
          : TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !context.mounted) return;
    final picked = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    if (!picked.isAfter(DateTime.now())) {
      AppSnackBar.showError(context, 'Choose a time in the future');
      return;
    }
    onChanged({...times.where((t) => t != current), picked}.toList()..sort());
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final time in times)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 18,
                  color: AppColor.primaryPink,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _pick(context, time),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        GroupMeetingFormat.dateTime(time),
                        style: AppTypography.bodyMedium.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove this time',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: p.textSecondary,
                  ),
                  onPressed: () =>
                      onChanged(times.where((t) => t != time).toList()),
                ),
              ],
            ),
          ),
        if (times.length < config.maxTimes)
          TextButton.icon(
            onPressed: () => _pick(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(
              times.isEmpty ? 'Add date and time' : 'Add another time',
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColor.primaryPink,
              padding: EdgeInsets.zero,
            ),
          ),
        if (times.length > 1)
          Text(
            'Your guests mark which times suit them, then you confirm one.',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
      ],
    );
  }
}
