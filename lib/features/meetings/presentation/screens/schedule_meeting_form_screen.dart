import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/meetings/presentation/bloc/meeting_state.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/member_selection_bottom_sheet.dart';
import '../bloc/meeting_bloc.dart';
import '../bloc/meeting_event.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:unity/widgets/google_map_location_picker_sheet.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

class ScheduleMeetingFormScreen extends StatefulWidget {
  /// Optionally pre-fill a peer (e.g. when navigated from a profile page)
  final String? prefilledPeerId;
  final String? prefilledPeerName;
  final String? prefilledPeerAvatar;
  final String? prefilledPeerCompanyName;

  const ScheduleMeetingFormScreen({
    super.key,
    this.prefilledPeerId,
    this.prefilledPeerName,
    this.prefilledPeerAvatar,
    this.prefilledPeerCompanyName,
  });

  @override
  State<ScheduleMeetingFormScreen> createState() =>
      _ScheduleMeetingFormScreenState();
}

class _ScheduleMeetingFormScreenState
    extends State<ScheduleMeetingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _placeController = TextEditingController();
  final _memberSearchController = TextEditingController();

  String? _selectedPeerId;
  String? _selectedPeerName;
  String? _selectedPeerAvatar;
  String? _selectedPeerCompanyName;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String _meetingType = 'In-Person'; // 'In-Person' or 'Virtual'

  List<Map<String, dynamic>> _members =
      MembersCacheService.instance.cachedMembers;
  bool _isLoadingMembers = false;

  @override
  void initState() {
    super.initState();
    _loadMembers();
    if (widget.prefilledPeerId != null) {
      _selectedPeerId = widget.prefilledPeerId;
      _selectedPeerName = widget.prefilledPeerName;
      _selectedPeerAvatar = widget.prefilledPeerAvatar;
      _selectedPeerCompanyName = widget.prefilledPeerCompanyName;
      _memberSearchController.text = widget.prefilledPeerName ?? '';
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _placeController.dispose();
    _memberSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    setState(() => _isLoadingMembers = true);
    try {
      final members = await MembersCacheService.instance.getMembers();
      if (mounted) setState(() => _members = members);
    } catch (_) {}
    if (mounted) setState(() => _isLoadingMembers = false);
  }

  String? _getMemberProp(Map<String, dynamic> member, String prop) {
    final user = member['user'] is Map
        ? member['user'] as Map<String, dynamic>
        : null;
    switch (prop) {
      case 'displayName':
        return (user?['name'] ??
                user?['display_name'] ??
                member['name'] ??
                member['display_name'] ??
                member['displayName'])
            ?.toString();
      case 'profilePhotoUrl':
        return (user?['profile_photo_url'] ??
                user?['avatar'] ??
                member['profile_photo_url'] ??
                member['profilePhotoUrl'])
            ?.toString();
      case 'companyName':
        return (user?['company_name'] ??
                user?['company'] ??
                member['company_name'] ??
                member['companyName'])
            ?.toString();
      default:
        return null;
    }
  }

  void _showMemberSelectionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: _memberSearchController.text,
        onSelect: (selectedMember) {
          setState(() {
            final user = selectedMember['user'] is Map
                ? selectedMember['user'] as Map<String, dynamic>
                : null;
            _selectedPeerId = selectedMember['id']?.toString() ??
                user?['id']?.toString() ??
                selectedMember['user_id']?.toString();
            _selectedPeerName = _getMemberProp(selectedMember, 'displayName');
            _selectedPeerAvatar = _getMemberProp(selectedMember, 'profilePhotoUrl');
            _selectedPeerCompanyName = _getMemberProp(selectedMember, 'companyName');
            _memberSearchController.text = _selectedPeerName ?? '';
          });
        },
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
            onPrimary: Colors.white,
            onSurface: Colors.black,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColor.buttonbackgroundcolor,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPeerId == null) {
      AppSnackBar.showError(context, 'Please select a peer to meet with');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      AppSnackBar.showError(context, 'Please select meeting date and time');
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

    context.read<MeetingBloc>().add(
      CreateMeetingRequestEvent(
        requesteeId: _selectedPeerId!,
        scheduledAt: scheduledDateTime,
        place: _placeController.text.trim(),
        message: _messageController.text.trim(),
      ),
    );
  }

  bool get _hasChanges =>
      _selectedPeerId != null ||
      _selectedDate != null ||
      _placeController.text.isNotEmpty ||
      _messageController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return BlocListener<MeetingBloc, MeetingState>(
      listener: (context, state) {
        if (state.successMessage == 'Meeting request sent successfully') {
          if (AccessControlService.isFreePeer) {
            Navigator.pop(context, true);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            AppSnackBar.showSuccess(
              context,
              'Meeting scheduled successfully!',
            );
            Navigator.pop(context, true);
          }
        } else if (state.error != null && !state.isSentLoading) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () => _hasChanges,
        child: Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(
            title: const Text('Schedule a Meeting'),
          ),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: MediaQuery.of(context).padding.bottom + 24,
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Member Picker ────────────────────────────────────────
                  Text('Meet With', style: AppTypography.label),
                  const SizedBox(height: 8),
                  _buildMemberSearchField(),
                  const SizedBox(height: 16),

                  // ── Date + Time Row ──────────────────────────────────────
                  Text('When', style: AppTypography.label),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _buildDateField()),
                      const SizedBox(width: 12),
                      Expanded(child: _buildTimeField()),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const SizedBox(height: 16),
                  _buildMeetingTypeSelector(),
                  const SizedBox(height: 16),
                  _buildMeetingPlaceSection(),
                  const SizedBox(height: 16),

                  // ── Message ──────────────────────────────────────────────
                  Text('Message', style: AppTypography.label),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText:
                          'E.g., Let us meet for collaboration discussion.',
                      hintStyle: AppTypography.inputHint,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColor.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppColor.buttonbackgroundcolor,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Please enter a message' : null,
                  ),
                  const SizedBox(height: 32),

                  // ── Submit Button ────────────────────────────────────────
                  BlocBuilder<MeetingBloc, MeetingState>(
                    builder: (context, state) => SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Send Meeting Request',
                        isLoading: state.isSentLoading,
                        onPressed: state.isSentLoading ? null : _handleSubmit,
                        backgroundColor: AppColor.buttonbackgroundcolor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildMemberSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _memberSearchController,
          readOnly: true,
          onTap: _showMemberSelectionSheet,
          decoration: InputDecoration(
            hintText: 'Select a peer to meet with...',
            hintStyle: AppTypography.inputHint,
            prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
            suffixIcon: _selectedPeerId != null
                ? IconButton(
                    icon: Icon(Icons.close, color: AppColor.iconSecondary),
                    onPressed: () => setState(() {
                      _selectedPeerId = null;
                      _selectedPeerName = null;
                      _selectedPeerAvatar = null;
                      _selectedPeerCompanyName = null;
                      _memberSearchController.clear();
                    }),
                  )
                : _isLoadingMembers
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
          ),
          validator: (_) =>
              _selectedPeerId == null ? 'Please select a peer' : null,
        ),
        if (_selectedPeerId != null && _selectedPeerName != null)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColor.buttonbackgroundcolor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                AppAvatarSizes.createWithFallback(
                  imageUrl: (_selectedPeerAvatar?.isNotEmpty ?? false)
                      ? _selectedPeerAvatar
                      : null,
                  userName: _selectedPeerName,
                  size: AppAvatarSizes.medium,
                  backgroundColor: AppColor.primary,
                  initialsTextColor: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedPeerName!.toUpperCase(),
                        style: TextStyle(
                          color: AppColor.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_selectedPeerCompanyName?.isNotEmpty ?? false)
                        Text(
                          _selectedPeerCompanyName!,
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  Icons.check_circle,
                  color: AppColor.buttonbackgroundcolor,
                  size: 20,
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDateField() => InkWell(
        onTap: _selectDate,
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: Icon(
              Icons.calendar_today,
              color: AppColor.iconSecondary,
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
          ),
          child: Text(
            _selectedDate == null
                ? 'Select Date'
                : DateFormat('dd MMM yyyy').format(_selectedDate!),
            style: AppTypography.input.withColor(
              _selectedDate == null
                  ? AppColor.textTertiary
                  : AppColor.textPrimary,
            ),
          ),
        ),
      );

  Widget _buildTimeField() => InkWell(
        onTap: _selectTime,
        child: InputDecorator(
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: Icon(
              Icons.access_time,
              color: AppColor.iconSecondary,
              size: 20,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
          ),
          child: Text(
            _selectedTime == null
                ? 'Select Time'
                : _selectedTime!.format(context),
            style: AppTypography.input.withColor(
              _selectedTime == null
                  ? AppColor.textTertiary
                  : AppColor.textPrimary,
            ),
          ),
        ),
      );

  Future<void> _openGoogleMapPicker() async {
    var status = await Permission.location.status;
    if (status.isDenied) {
      status = await Permission.location.request();
    }

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => GoogleMapLocationPickerSheet(
        initialLocation: _placeController.text,
        autoLocateOnOpen: true,
        onLocationSelected: (locationName, lat, lng) {
          setState(() {
            _placeController.text = locationName;
          });
        },
      ),
    );
  }

  Widget _buildMeetingTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Meeting Mode', style: AppTypography.label),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_meetingType != 'In-Person') {
                      setState(() {
                        _meetingType = 'In-Person';
                        _placeController.clear();
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _meetingType == 'In-Person'
                          ? AppColor.buttonbackgroundcolor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 18,
                          color: _meetingType == 'In-Person'
                              ? Colors.white
                              : AppColor.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'In-Person',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _meetingType == 'In-Person'
                                ? Colors.white
                                : AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_meetingType != 'Virtual') {
                      setState(() {
                        _meetingType = 'Virtual';
                        _placeController.text = 'Google Meet';
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _meetingType == 'Virtual'
                          ? AppColor.buttonbackgroundcolor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.videocam,
                          size: 18,
                          color: _meetingType == 'Virtual'
                              ? Colors.white
                              : AppColor.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Virtual / Online',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _meetingType == 'Virtual'
                                ? Colors.white
                                : AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMeetingPlaceSection() {
    if (_meetingType == 'Virtual') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Virtual Platform / Link', style: AppTypography.label),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildVirtualChip('Google Meet', Icons.video_call),
                const SizedBox(width: 8),
                _buildVirtualChip('Zoom Meeting', Icons.videocam),
                const SizedBox(width: 8),
                _buildVirtualChip('MS Teams', Icons.groups),
                const SizedBox(width: 8),
                _buildVirtualChip('WhatsApp Call', Icons.call),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _placeController,
            readOnly: false,
            decoration: InputDecoration(
              hintText: 'Select platform above or type custom link...',
              hintStyle: AppTypography.inputHint.copyWith(
                color: Colors.grey.shade400,
              ),
              prefixIcon: Icon(
                Icons.link,
                color: AppColor.buttonbackgroundcolor,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColor.borderLight),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColor.borderLight),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppColor.buttonbackgroundcolor,
                  width: 2,
                ),
              ),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Please enter meeting platform/link' : null,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Meeting Place', style: AppTypography.label),
            GestureDetector(
              onTap: _openGoogleMapPicker,
              child: Row(
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 16,
                    color: AppColor.buttonbackgroundcolor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Pick on Google Map',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _placeController,
          readOnly: false,
          decoration: InputDecoration(
            hintText: 'Type cafe/place name or pick on Google Map...',
            hintStyle: AppTypography.inputHint.copyWith(
              color: Colors.grey.shade400,
            ),
            prefixIcon: Icon(
              Icons.location_on,
              color: AppColor.buttonbackgroundcolor,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                Icons.map,
                color: AppColor.buttonbackgroundcolor,
              ),
              onPressed: _openGoogleMapPicker,
              tooltip: 'Select on Google Map',
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColor.borderLight),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: AppColor.buttonbackgroundcolor,
                width: 2,
              ),
            ),
          ),
          validator: (v) =>
              v == null || v.trim().isEmpty ? 'Please enter meeting place' : null,
        ),
      ],
    );
  }

  Widget _buildVirtualChip(String label, IconData icon) {
    final isSelected = _placeController.text.startsWith(label);
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: isSelected ? Colors.white : AppColor.buttonbackgroundcolor,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? Colors.white : AppColor.textPrimary,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColor.buttonbackgroundcolor,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isSelected
              ? AppColor.buttonbackgroundcolor
              : AppColor.borderLight,
        ),
      ),
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _placeController.text = label;
          });
        }
      },
    );
  }
}


