import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/services/firebase_analytics_service.dart';
import '../bloc/p2p_meeting_bloc.dart';
import '../bloc/p2p_meeting_event.dart';
import '../bloc/p2p_meeting_state.dart';
import '../widgets/member_selection_bottom_sheet.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/p2p_meeting_creative_card.dart';

class PeerMeetingFormScreen extends StatefulWidget {
  final String? prefilledPeerName;
  final DateTime? prefilledDate;
  final String? prefilledPlace;
  final String? prefilledPeerId;
  final String? prefilledPeerAvatar;
  final String? prefilledPeerCompanyName;
  final String? prefilledPeerDesignation;
  final String? prefilledPeerCategory;

  const PeerMeetingFormScreen({
    super.key,
    this.prefilledPeerName,
    this.prefilledDate,
    this.prefilledPlace,
    this.prefilledPeerId,
    this.prefilledPeerAvatar,
    this.prefilledPeerCompanyName,
    this.prefilledPeerDesignation,
    this.prefilledPeerCategory,
  });

  @override
  State<PeerMeetingFormScreen> createState() => _PeerMeetingFormScreenState();
}

class _PeerMeetingFormScreenState extends State<PeerMeetingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _placeController = TextEditingController();
  final _remarksController = TextEditingController();
  final _memberSearchController = TextEditingController();

  final GlobalKey _cardKey = GlobalKey();
  bool _isAutoSubmitting = false;

  DateTime? _selectedDate;
  String? _selectedPeerId;
  String? _selectedPeerName;
  List<Map<String, dynamic>> _members =
      MembersCacheService.instance.cachedMembers;


  final ImagePicker _imagePicker = ImagePicker();
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    // Reset form state in Bloc to avoid auto-submitting or showing old uploads
    context.read<P2PMeetingBloc>().add(const ResetP2PMeetingFormEvent());
    _loadMembers();
    FirebaseAnalyticsService.logScreenView(screenName: 'PeerMeetingFormScreen');

    if (widget.prefilledPeerName != null) {
      _selectedPeerName = widget.prefilledPeerName;
      _memberSearchController.text = widget.prefilledPeerName!;
      _selectedPeerId = widget.prefilledPeerId;
    }
    if (widget.prefilledDate != null) {
      _selectedDate = widget.prefilledDate;
    }
    if (widget.prefilledPlace != null) {
      _placeController.text = widget.prefilledPlace!;
    }
  }

  @override
  void dispose() {
    _placeController.dispose();
    _remarksController.dispose();
    _memberSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      _members = await MembersCacheService.instance.getMembers();
      if (mounted) setState(() {});
    } catch (_) {}
  }


  Future<void> _selectDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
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
    if (picked != null) {
      setState(() => _selectedDate = picked);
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
      builder: (context) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: _memberSearchController.text,
        onSelect: (selectedMember) {
          setState(() {
            _selectedPeerId = selectedMember['id']?.toString();
            final user = selectedMember['user'] is Map
                ? selectedMember['user'] as Map<String, dynamic>
                : null;
            _selectedPeerName =
                (user?['name'] ??
                        user?['display_name'] ??
                        selectedMember['name'] ??
                        selectedMember['display_name'] ??
                        '')
                    .toString();
            _memberSearchController.text = _selectedPeerName ?? '';
          });
        },
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (image != null) {
        final file = File(image.path);
        final size = await file.length();
        if (size > 10 * 1024 * 1024) {
          if (mounted) {
            AppSnackBar.showError(context, 'File Size Exceeds 10MB Limit');
          }
          return;
        }
        setState(() => _pickedImage = file);
        if (mounted) {
          context.read<P2PMeetingBloc>().add(UploadP2PMeetingMediaEvent(file));
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error Picking Image: ${e.toString()}');
      }
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(
                  Icons.photo_library,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.camera_alt,
                  color: AppColor.buttonbackgroundcolor,
                ),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<P2PMeetingBloc, P2PMeetingState>(
      listener: (context, state) {
        if (state.submissionSuccess) {
          FirebaseAnalyticsService.logEvent(
            name: 'submit_peer_meeting_success',
            parameters: {'peer_user_id': _selectedPeerId ?? ''},
          );
          context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
          context.read<ProfileBloc>().add(
            const LoadProfileEvent(isOwnProfile: true),
          );
          setState(() {
            _isAutoSubmitting = false;
          });
          if (AccessControlService.isFreePeer) {
            Navigator.pop(context, true);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            AppSnackBar.showSuccess(
              context,
              state.successMessage ?? 'Meeting logged successfully',
            );
            CoinNotificationDialog.show(
              context,
              coinsEarned: 3000,
              activityName: 'P2P Meeting',
              impactEarned: 1,
              message: 'Peers Global Coins for P2P Meeting',
              isManual: true,
            ).then((_) {
              if (context.mounted) {
                Navigator.pop(context, true);
              }
            });
          }
        } else if (state.error != null) {
          setState(() {
            _isAutoSubmitting = false;
          });
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () => _placeController.text.trim().isNotEmpty ||
            _remarksController.text.trim().isNotEmpty ||
            _memberSearchController.text.trim().isNotEmpty ||
            _selectedDate != null ||
            _selectedPeerId != null ||
            _pickedImage != null,
        child: Scaffold(
          backgroundColor: AppColor.backgroundLight,
          appBar: SharedAppBar(title: const Text('Log a Peer Meeting')),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel('Meeting With'),
                const SizedBox(height: 8),
                _buildMemberSearchField(),
                const SizedBox(height: 16),
                _buildLabel('Meeting Date'),
                const SizedBox(height: 8),
                _buildDateField(),
                const SizedBox(height: 16),
                _buildMeetingPlaceField(),
                const SizedBox(height: 16),
                _buildTextArea(
                  controller: _remarksController,
                  label: 'Remarks',
                  hint: 'Enter Meeting Remarks (E.g., First P2P Sync...)',
                ),
                const SizedBox(height: 16),
                _buildLabel('Media Attachment'),
                const SizedBox(height: 8),
                _buildAttachmentSection(),
                const SizedBox(height: 16),
                _buildLabel('Completed Meeting Card Preview'),
                const SizedBox(height: 8),
                _buildCreativeCardPreview(),
                const SizedBox(height: 24),
                BlocBuilder<P2PMeetingBloc, P2PMeetingState>(
                  builder: (context, state) => SizedBox(
                    width: double.infinity,
                    child: PrimaryPillButton(
                      label: 'Submit Meeting',
                      onPressed:
                          (state.isSubmitting ||
                              state.isUploadingMedia ||
                              _isAutoSubmitting)
                           ? null
                           : _onSubmit,
                      isLoading:
                          state.isSubmitting ||
                          state.isUploadingMedia ||
                          _isAutoSubmitting,
                      backgroundColor: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildLabel(String title) => Text(title, style: AppTypography.label);

  Widget _buildMemberSearchField() {
    final selectedMember = _members.firstWhere(
      (m) => m['id']?.toString() == _selectedPeerId,
      orElse: () => {},
    );
    final user = selectedMember['user'] is Map
        ? selectedMember['user'] as Map<String, dynamic>
        : null;
    final photo =
        (user?['profile_photo_url'] ??
                selectedMember['profile_photo_url'] ??
                widget.prefilledPeerAvatar ??
                '')
            .toString();
    final company =
        (user?['company_name'] ??
                selectedMember['company_name'] ??
                widget.prefilledPeerCompanyName ??
                '')
            .toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _memberSearchController,
          readOnly: true,
          onTap: _showMemberSelectionSheet,
          decoration: InputDecoration(
            hintText: 'Select A Member To Meet With...',
            hintStyle: AppTypography.inputHint,
            prefixIcon: Icon(Icons.search, color: AppColor.iconSecondary),
            suffixIcon: _selectedPeerId != null
                ? IconButton(
                    icon: Icon(Icons.close, color: AppColor.iconSecondary),
                    onPressed: () => setState(() {
                      _selectedPeerId = null;
                      _selectedPeerName = null;
                      _memberSearchController.clear();
                    }),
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
          ),
          validator: (v) =>
              _selectedPeerId == null ? 'Please select a member' : null,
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
                  imageUrl: photo.isEmpty ? null : photo,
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
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (company.isNotEmpty)
                        Text(
                          company,
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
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
        prefixIcon: Icon(Icons.calendar_today, color: AppColor.iconSecondary),
        suffixIcon: Icon(Icons.arrow_drop_down, color: AppColor.iconTertiary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColor.borderLight),
        ),
      ),
      child: Text(
        _selectedDate == null
            ? 'Select meeting date'
            : DateFormat('yyyy-MM-dd').format(_selectedDate!),
        style: AppTypography.input.withColor(
          _selectedDate == null ? AppColor.textTertiary : AppColor.textPrimary,
        ),
      ),
    ),
  );

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildLabel(label),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        maxLines: 5,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.all(16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColor.borderLight),
          ),
        ),
        validator: (v) =>
            v == null || v.isEmpty ? 'Please enter remarks' : null,
      ),
    ],
  );

  Widget _buildMeetingPlaceField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Meeting Place'),
        const SizedBox(height: 8),
        TextFormField(
          controller: _placeController,
          readOnly: true,
          decoration: InputDecoration(
            hintText: 'Select meeting place (city)',
            hintStyle: AppTypography.inputHint.copyWith(
              color: Colors.grey.shade400,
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
          validator: (v) =>
              v == null || v.isEmpty ? 'Please enter meeting place' : null,
        ),
      ],
    );
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      AppSnackBar.showError(context, 'Please Select Meeting Date');
      return;
    }
    if (_selectedPeerId == null) {
      AppSnackBar.showError(context, 'Please Select A Member To Meet With');
      return;
    }

    if (AccessControlService.isFreePeer) {
      Navigator.pop(context);
      Navigator.push(context, SubscriptionScreen.route());
      return;
    }

    FirebaseAnalyticsService.logButtonPress(
      buttonId: 'submit_peer_meeting',
      screenName: 'PeerMeetingFormScreen',
    );

    setState(() {
      _isAutoSubmitting = true;
    });

    File? capturedImage;
    try {
      final RenderRepaintBoundary? boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary != null) {
        await Future.delayed(const Duration(milliseconds: 100));
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

        if (byteData != null) {
          final buffer = byteData.buffer.asUint8List();
          final directory = await getTemporaryDirectory();
          final String fileName =
              'P2P_Meeting_Card_${DateTime.now().millisecondsSinceEpoch}.png';
          final imagePath = '${directory.path}/$fileName';
          final imageFile = File(imagePath);
          await imageFile.writeAsBytes(buffer);
          capturedImage = imageFile;
        }
      }
    } catch (e) {
      debugPrint('Error generating card: ${e.toString()}');
    }

    if (mounted) {
      final bloc = context.read<P2PMeetingBloc>();
      bloc.add(
        SubmitP2PMeetingEvent(
          peerUserId: _selectedPeerId!,
          peerUserName: _selectedPeerName!,
          meetingDate: _selectedDate!,
          meetingPlace: _placeController.text.trim(),
          remarks: _remarksController.text.trim(),
          mediaFileIds: bloc.state.uploadedMediaId != null
              ? [bloc.state.uploadedMediaId!]
              : null,
          creativeImage: capturedImage,
        ),
      );
    }
  }

  Widget _buildAttachmentSection() {
    return BlocBuilder<P2PMeetingBloc, P2PMeetingState>(
      builder: (context, state) {
        final bool isButtonDisabled =
            state.isSubmitting || state.isUploadingMedia || _isAutoSubmitting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: isButtonDisabled ? null : _showImageSourceSheet,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isButtonDisabled ? Colors.grey.shade50 : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isButtonDisabled
                            ? Colors.grey.shade200
                            : AppColor.buttonbackgroundcolor.withValues(
                                alpha: 0.1,
                              ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.attach_file,
                        color: isButtonDisabled
                            ? Colors.grey.shade500
                            : AppColor.buttonbackgroundcolor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Add Media / Photo',
                      style: AppTypography.bodyMedium.copyWith(
                        color: isButtonDisabled
                            ? Colors.grey.shade500
                            : Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            if (_pickedImage != null) ...[
              const SizedBox(height: 16),
              Stack(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(_pickedImage!, fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    top: -4,
                    right: -4,
                    child: IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                      onPressed: () {
                        setState(() => _pickedImage = null);
                        context.read<P2PMeetingBloc>().add(
                          const ResetP2PMeetingFormEvent(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
            if (state.isUploadingMedia)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Uploading media...',
                      style: AppTypography.caption.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            if (state.uploadedMediaId != null &&
                _pickedImage != null &&
                !state.isUploadingMedia)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Media uploaded successfully',
                      style: AppTypography.caption.copyWith(
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCreativeCardPreview() {
    if (_selectedPeerId == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        alignment: Alignment.center,
        child: Text(
          'Select a peer above to generate your Completed P2P Meeting card.',
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            color: Colors.grey.shade500,
            fontStyle: FontStyle.italic,
          ),
        ),
      );
    }

    final selectedMember = _members.firstWhere(
      (m) => m['id']?.toString() == _selectedPeerId,
      orElse: () => {},
    );
    final user = selectedMember['user'] is Map
        ? selectedMember['user'] as Map<String, dynamic>
        : null;
    final peerAvatar =
        (user?['profile_photo_url'] ??
                selectedMember['profile_photo_url'] ??
                widget.prefilledPeerAvatar ??
                '')
            .toString();
    final peerCompany =
        (user?['company_name'] ??
                selectedMember['company_name'] ??
                widget.prefilledPeerCompanyName ??
                '')
            .toString();
    final peerDesignation =
        (user?['designation'] ??
                selectedMember['designation'] ??
                widget.prefilledPeerDesignation ??
                '')
            .toString();
    final peerCategory =
        (selectedMember['category'] ??
                selectedMember['businessSubCategory'] ??
                user?['category'] ??
                widget.prefilledPeerCategory ??
                '')
            .toString();

    final profileState = context.read<ProfileBloc>().state;
    final profile = profileState is ProfileSuccess
        ? profileState.profile
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RepaintBoundary(
          key: _cardKey,
          child: P2PMeetingCreativeCard(
            myName: profile?.fullName ?? 'Entrepreneur',
            myAvatarUrl: profile?.avatar,
            myDesignation: profile?.designation,
            myCompanyName: profile?.companyName,
            myCategory: profile?.category ?? profile?.businessSubCategory ?? '',
            peerName: _selectedPeerName ?? 'Peer',
            peerAvatarUrl: peerAvatar.isEmpty ? null : peerAvatar,
            peerCompanyName: peerCompany,
            peerDesignation: peerDesignation,
            peerCategory: peerCategory,
            showLogo: true,
          ),
        ),
        if (_isAutoSubmitting)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  'Generating & uploading completed meeting card...',
                  style: AppTypography.caption.copyWith(
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}


