import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../features/meetings/presentation/bloc/meeting_bloc.dart';
import '../features/meetings/presentation/bloc/meeting_event.dart';
import '../features/meetings/presentation/bloc/meeting_state.dart';

import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class ScheduleMeetingDialog extends StatefulWidget {
  final String peerId;
  final String peerName;
  final VoidCallback? onMeetingScheduled;

  const ScheduleMeetingDialog({
    super.key,
    required this.peerId,
    required this.peerName,
    this.onMeetingScheduled,
  });

  @override
  State<ScheduleMeetingDialog> createState() => _ScheduleMeetingDialogState();
}

class _ScheduleMeetingDialogState extends State<ScheduleMeetingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _placeController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _messageController.dispose();
    _placeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final firstDate = now;
    final lastDate = now.add(const Duration(days: 365));

    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? firstDate,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: ColorScheme.light(primary: AppColor.primary)),
          child: child!,
        );
      },
    );

    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(
            context,
          ).copyWith(colorScheme: ColorScheme.light(primary: AppColor.primary)),
          child: child!,
        );
      },
    );

    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _scheduleMeeting() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    if (AccessControlService.isFreePeer) {
      Navigator.pop(context, true);
      Navigator.push(context, SubscriptionScreen.route());
      return;
    }

    final scheduledDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    setState(() => _isSubmitting = true);

    context.read<MeetingBloc>().add(
      CreateMeetingRequestEvent(
        requesteeId: widget.peerId,
        scheduledAt: scheduledDateTime,
        place: _placeController.text.trim(),
        message: _messageController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MeetingBloc, MeetingState>(
      listener: (context, state) {
        if (_isSubmitting) {
          if (state.successMessage == 'Meeting request sent successfully') {
            setState(() => _isSubmitting = false);
            widget.onMeetingScheduled?.call();
            if (AccessControlService.isFreePeer) {
              Navigator.pop(context, true);
              Navigator.push(context, SubscriptionScreen.route());
            } else {
              Navigator.pop(context, true);
            }
          } else if (state.error != null && state.isSentLoading == false) {
            setState(() => _isSubmitting = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                backgroundColor: AppColor.error,
              ),
            );
          }
        }
      },
      builder: (context, state) {
        final isLoading = _isSubmitting || state.isSentLoading;

        return Dialog(
          backgroundColor: AppColor.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Schedule Meeting', style: AppTypography.h3),
                    Text(
                      'with ${widget.peerName}',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    _FieldLabel('Message'),
                    TextFormField(
                      controller: _messageController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'What is this meeting about?',
                      ),
                      validator: (val) =>
                          (val == null || val.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    _FieldLabel('Place'),
                    TextFormField(
                      controller: _placeController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        hintText: 'Select meeting place (city)',
                      ),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => CitySearchBottomSheet(
                            onCitySelected: (city, countryName) {
                              _placeController.text = '${city.name}, $countryName';
                            },
                          ),
                        );
                      },
                      validator: (val) =>
                          (val == null || val.isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            label: 'Date',
                            value: _selectedDate == null
                                ? 'Select Date'
                                : DateFormat('dd/MM/yy').format(_selectedDate!),
                            icon: Icons.calendar_today,
                            onTap: () => _selectDate(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _PickerTile(
                            label: 'Time',
                            value: _selectedTime == null
                                ? 'Select Time'
                                : _selectedTime!.format(context),
                            icon: Icons.access_time,
                            onTap: () => _selectTime(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PrimaryPillButton(
                            onPressed: isLoading ? null : _scheduleMeeting,
                            isLoading: isLoading,
                            label: 'Schedule',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel(this.label);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(label, style: AppTypography.labelMedium),
  );
}

class _PickerTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: AppColor.borderDark),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    value,
                    style: AppTypography.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, size: 18, color: AppColor.primary),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
