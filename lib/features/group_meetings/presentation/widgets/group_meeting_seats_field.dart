import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_params.dart';
import 'group_meeting_surfaces.dart';

/// 2, 3, 4 or a typed number of guests, inside the admin's limits.
class GroupMeetingSeatsField extends StatefulWidget {
  final int seats;
  final GroupMeetingConfig config;

  /// 0 while the custom field is empty.
  final ValueChanged<int> onChanged;

  const GroupMeetingSeatsField({
    super.key,
    required this.seats,
    required this.config,
    required this.onChanged,
  });

  @override
  State<GroupMeetingSeatsField> createState() => _GroupMeetingSeatsFieldState();
}

class _GroupMeetingSeatsFieldState extends State<GroupMeetingSeatsField> {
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
          const SizedBox(height: 12),
          TextField(
            controller: _number,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
            decoration: groupMeetingInputDecoration(context, 'Number of guests')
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
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColor.primaryBlue : p.surface,
            borderRadius: BorderRadius.circular(12),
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
