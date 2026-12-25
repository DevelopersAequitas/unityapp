import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/core/services/activity_limits_service.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/theme/app_typography.dart';
import 'package:unity_app/core/widgets/common_peer_selector_sheet.dart';
import 'package:unity_app/features/p2p_meetings/domain/usecases/send_p2p_meeting_request_usecase.dart';
import 'package:unity_app/features/p2p_meetings/presentation/bloc/schedule_p2p_meeting_bloc.dart';
import 'package:unity_app/features/p2p_meetings/presentation/bloc/schedule_p2p_meeting_event.dart';
import 'package:unity_app/features/p2p_meetings/presentation/bloc/schedule_p2p_meeting_state.dart';
import 'package:unity_app/features/p2p_meetings/presentation/widgets/common/p2p_meeting_location_field.dart';
import 'package:unity_app/core/utils/app_date_formatter.dart';
import 'package:unity_app/features/peers/domain/entities/peer_entity.dart';

class ScheduleP2pMeetingSheet extends StatefulWidget {
  final PeerEntity? initialPeer;
  final VoidCallback onSuccess;

  const ScheduleP2pMeetingSheet({
    super.key,
    this.initialPeer,
    required this.onSuccess,
  });

  static Future<void> show(
    BuildContext context, {
    PeerEntity? initialPeer,
    required VoidCallback onSuccess,
  }) async {
    if (!await ActivityLimitsService.instance.allowOrUpgrade('p2p_request.send') ||
        !context.mounted) {
      return;
    }
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BlocProvider(
        create: (c) {
          final bloc = ScheduleP2pMeetingBloc(
            sendP2pMeetingRequestUseCase: c
                .read<SendP2pMeetingRequestUseCase>(),
          );
          if (initialPeer != null) {
            bloc.add(ScheduleP2pMeetingPeerSelected(initialPeer));
          }
          return bloc;
        },
        child: ScheduleP2pMeetingSheet(
          initialPeer: initialPeer,
          onSuccess: onSuccess,
        ),
      ),
    );
  }

  @override
  State<ScheduleP2pMeetingSheet> createState() =>
      _ScheduleP2pMeetingSheetState();
}

class _ScheduleP2pMeetingSheetState extends State<ScheduleP2pMeetingSheet> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final _placeCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _placeCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPeer() async {
    final peer = await CommonPeerSelectorSheet.show(
      context,
      title: 'Select Peer to Schedule',
      actionName: 'schedule a 1-to-1 meeting with',
      requirePro: !ActivityLimitsService.instance.canChooseFreePeers(
        'p2p_meeting',
      ),
    );
    if (peer != null && mounted) {
      context.read<ScheduleP2pMeetingBloc>().add(
        ScheduleP2pMeetingPeerSelected(peer),
      );
    }
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColor.primaryPink,
              onPrimary: Colors.white,
              onSurface: AppColor.lightTextPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 11, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColor.primaryPink,
              onPrimary: Colors.white,
              onSurface: AppColor.lightTextPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (t == null || !mounted) return;
    setState(() {
      _selectedDate = d;
      _selectedTime = t;
    });
    final localDateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    final utcFormatted = AppDateFormatter.toUtcString(localDateTime);
    context.read<ScheduleP2pMeetingBloc>().add(
      ScheduleP2pMeetingDateTimeChanged(utcFormatted),
    );
  }

  String _formatDisplayDateTime() {
    if (_selectedDate == null || _selectedTime == null) return '';
    final localDateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
    return AppDateFormatter.formatDateTime(localDateTime);
  }

  void _submit() {
    final bloc = context.read<ScheduleP2pMeetingBloc>();
    if (bloc.state.selectedPeer == null) {
      _showError('Please select a peer');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      _showError('Please select meeting date & time');
      return;
    }
    if (_placeCtrl.text.trim().isEmpty) {
      _showError('Please enter a meeting place or link');
      return;
    }

    bloc.add(ScheduleP2pMeetingPlaceChanged(_placeCtrl.text.trim()));
    bloc.add(ScheduleP2pMeetingMessageChanged(_messageCtrl.text.trim()));
    bloc.add(const ScheduleP2pMeetingSubmitted());
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScheduleP2pMeetingBloc, ScheduleP2pMeetingState>(
      listener: (context, state) {
        if (state.status == ScheduleP2pMeetingStatus.success) {
          Navigator.pop(context);
          widget.onSuccess();
        } else if (state.status == ScheduleP2pMeetingStatus.failure &&
            state.errorMessage != null) {
          _showError(state.errorMessage!);
        }
      },
      builder: (context, state) {
        final isLoading = state.status == ScheduleP2pMeetingStatus.submitting;
        final bottomInset = math.max(
          MediaQuery.viewInsetsOf(context).bottom,
          math.max(
            MediaQuery.viewPaddingOf(context).bottom,
            MediaQuery.paddingOf(context).bottom,
          ),
        );
        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: bottomInset + 20,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColor.lightBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        gradient: AppColor.brandGradient,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Schedule P2P Meeting',
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: AppColor.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _PickerTile(
                  icon: Icons.person_outline,
                  label:
                      state.selectedPeer?.displayName ?? 'Select Peer Member',
                  isSelected: state.selectedPeer != null,
                  onTap: _pickPeer,
                ),
                const SizedBox(height: 12),
                _PickerTile(
                  icon: Icons.calendar_today_outlined,
                  label: _selectedDate == null
                      ? 'Select Date & Time'
                      : _formatDisplayDateTime(),
                  isSelected: _selectedDate != null,
                  onTap: _pickDateTime,
                ),
                const SizedBox(height: 12),
                P2pMeetingLocationField(
                  controller: _placeCtrl,
                  initialType: 'In-Person',
                  isScheduling: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageCtrl,
                  maxLines: 2,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13,
                    color: AppColor.lightTextPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Invitation Message (optional)',
                    labelStyle: AppTypography.bodySmall.copyWith(
                      fontSize: 12.5,
                      color: AppColor.lightTextSecondary,
                    ),
                    prefixIcon: const Icon(
                      Icons.message_outlined,
                      size: 20,
                      color: AppColor.primaryPink,
                    ),
                    filled: true,
                    fillColor: AppColor.lightSurface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColor.lightBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppColor.lightBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: AppColor.primaryPink,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: AppColor.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColor.primaryPink.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Send Invitation',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColor.badgePinkBg.withValues(alpha: 0.35)
              : AppColor.lightSurface,
          border: Border.all(
            color: isSelected
                ? AppColor.primaryPink.withValues(alpha: 0.5)
                : AppColor.lightBorder,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? AppColor.primaryPink
                  : AppColor.lightTextSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: isSelected
                      ? AppColor.lightTextPrimary
                      : AppColor.lightTextSecondary,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 18,
              color: isSelected
                  ? AppColor.primaryPink
                  : AppColor.lightTextSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
