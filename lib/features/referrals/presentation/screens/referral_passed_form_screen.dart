import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/features/p2p_meetings/presentation/widgets/member_selection_bottom_sheet.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/services/contacts_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import '../bloc/referral_bloc.dart';
import '../bloc/referral_event.dart';
import '../bloc/referral_state.dart';
import '../widgets/referral_contact_picker_sheet.dart';

class ReferralPassedFormScreen extends StatefulWidget {
  const ReferralPassedFormScreen({super.key});

  @override
  State<ReferralPassedFormScreen> createState() =>
      _ReferralPassedFormScreenState();
}

class _ReferralPassedFormScreenState extends State<ReferralPassedFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _referralOfController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _remarksController = TextEditingController();
  final _thankYouToController = TextEditingController();

  DateTime? _selectedDate;
  String? _selectedToUserId;
  String? _selectedReferralType;
  int? _hotValue;

  List<Map<String, dynamic>> _members = [];

  final List<String> _referralTypes = [
    'customer_referral',
    'b2b_referral',
    'b2g_referral',
    'collaborative_projects',
    'referral_partnerships',
    'vendor_referrals',
    'others',
  ];

  final List<int> _hotValues = [1, 2, 3, 4, 5];

  @override
  void initState() {
    super.initState();
    context.read<ReferralBloc>().add(const ResetReferralFormStateEvent());
    _members = MembersCacheService.instance.cachedMembers;
    _loadMembers();
  }

  @override
  void dispose() {
    _referralOfController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _remarksController.dispose();
    _thankYouToController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final list = await MembersCacheService.instance.getMembers();
      if (mounted) setState(() => _members = list);
    } catch (_) {}
  }

  void _showPeerPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MemberSelectionBottomSheet(
        members: _members,
        initialQuery: '',
        onSelect: (selectedMember) {
          setState(() {
            _selectedToUserId = selectedMember['id']?.toString();
            final name =
                selectedMember['display_name']?.toString() ??
                selectedMember['name']?.toString() ??
                '';
            _thankYouToController.text = name;
          });
        },
      ),
    );
  }

  Future<void> _pickFromContacts() async {
    final granted = await ContactsService.requestPermission();
    if (!granted && mounted) {
      AppSnackBar.showError(context, 'Contacts access is required.');
      return;
    }

    try {
      final contacts = await ContactsService.getContactsWithPhone();
      if (!mounted) return;
      if (contacts.isEmpty) {
        AppSnackBar.showInfo(context, 'No contacts with phone numbers found.');
        return;
      }

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (ctx) => ReferralContactPickerSheet(
          contacts: contacts,
          onSelect: (result) {
            _referralOfController.text = result.displayName;
            _phoneController.text = result.phone;
            if (result.email != null && result.email!.isNotEmpty) {
              _emailController.text = result.email!;
            }
            if (result.address != null && result.address!.isNotEmpty) {
              _addressController.text = result.address!;
            }
            setState(() {});
            Navigator.pop(ctx);
          },
        ),
      );
    } catch (e) {
      if (mounted)
        AppSnackBar.showError(context, 'Could not load contacts: $e');
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedDate == null) {
      AppSnackBar.showError(context, 'Please select referral date');
      return;
    }

    if (_selectedToUserId == null || _selectedToUserId!.isEmpty) {
      AppSnackBar.showError(context, 'Please select a peer for Thank You To');
      return;
    }

    if (_selectedReferralType == null || _selectedReferralType!.isEmpty) {
      AppSnackBar.showError(context, 'Please select referral type');
      return;
    }

    if (_hotValue == null) {
      AppSnackBar.showError(context, 'Please select hot value');
      return;
    }

    final formattedDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);

    context.read<ReferralBloc>().add(
      SubmitReferralFormEvent(
        toUserId: _selectedToUserId!,
        referralType: _selectedReferralType!,
        referralDate: formattedDate,
        referralOf: _referralOfController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim().isNotEmpty
            ? _emailController.text.trim()
            : null,
        address: _addressController.text.trim().isNotEmpty
            ? _addressController.text.trim()
            : null,
        hotValue: _hotValue!,
        remarks: _remarksController.text.trim().isNotEmpty
            ? _remarksController.text.trim()
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ReferralBloc, ReferralState>(
      listenWhen: (prev, current) =>
          prev.isSubmitting != current.isSubmitting ||
          prev.submissionSuccess != current.submissionSuccess ||
          prev.error != current.error,
      listener: (context, state) {
        if (state.submissionSuccess) {
          try {
            context.read<CoinBloc>().add(
              const RefreshCoinsEvent(isSilent: true),
            );
            context.read<ProfileBloc>().add(
              const LoadProfileEvent(isOwnProfile: true),
            );
          } catch (_) {}

          AppSnackBar.showSuccess(context, 'Referral submitted successfully!');

          CoinNotificationDialog.show(
            context,
            coinsEarned: 3000,
            message: AppEnvironment.product == Product.fampreneur
                ? 'Fem Coins for Referral Passed'
                : (AppEnvironment.product == Product.greenpreneur
                      ? 'Greenpreneur Coins for Referral Passed'
                      : 'Peers Global Coins for Referral Passed'),
            activityName: 'Referral Passed',
            impactEarned: 1,
            transactionId:
                state.submissionActivityId ??
                'referral_${DateTime.now().millisecondsSinceEpoch}',
            isManual: true,
          ).then((_) {
            if (context.mounted) Navigator.pop(context, true);
          });
        } else if (state.error != null) {
          AppSnackBar.showError(context, state.error!);
        }
      },
      child: FormDiscardBarrier(
        hasUnsavedChanges: () =>
            _referralOfController.text.trim().isNotEmpty ||
            _phoneController.text.trim().isNotEmpty ||
            _emailController.text.trim().isNotEmpty ||
            _addressController.text.trim().isNotEmpty ||
            _remarksController.text.trim().isNotEmpty ||
            _thankYouToController.text.trim().isNotEmpty ||
            _selectedDate != null ||
            _selectedToUserId != null ||
            _selectedReferralType != null ||
            _hotValue != null,
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: const SharedAppBar(titleText: 'Submit a Referral'),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionHeader('Referral Details'),
                  const SizedBox(height: 12),
                  _buildThankYouToField(),
                  const SizedBox(height: 14),
                  _buildReferralTypeDropdown(),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    'Client / Contact Info',
                    onPickContact: _pickFromContacts,
                  ),
                  const SizedBox(height: 12),
                  _buildTextField(
                    controller: _referralOfController,
                    label: 'Referral Of (Client Name) *',
                    hint: 'Enter client name',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter client name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _buildTextField(
                    controller: _phoneController,
                    label: 'Phone Number *',
                    hint: 'Enter phone number',
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter phone number'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  _buildTextField(
                    controller: _emailController,
                    label: 'Email (Optional)',
                    hint: 'Enter email address',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  _buildTextField(
                    controller: _addressController,
                    label: 'Address (Optional)',
                    hint: 'Enter address or city',
                  ),
                  const SizedBox(height: 20),
                  _buildSectionHeader('Rating & Remarks'),
                  const SizedBox(height: 12),
                  _buildHotValueSelector(),
                  const SizedBox(height: 14),
                  _buildTextField(
                    controller: _remarksController,
                    label: 'Remarks (Optional)',
                    hint: 'Add any specific notes or context...',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 28),
                  BlocBuilder<ReferralBloc, ReferralState>(
                    builder: (context, state) => SizedBox(
                      width: double.infinity,
                      child: PrimaryPillButton(
                        label: 'Submit Referral',
                        onPressed: state.isSubmitting ? null : _handleSubmit,
                        isLoading: state.isSubmitting,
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

  Widget _buildSectionHeader(String title, {VoidCallback? onPickContact}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
        ),
        if (onPickContact != null)
          TextButton.icon(
            onPressed: onPickContact,
            icon: Icon(
              Icons.contacts,
              size: 18,
              color: AppColor.buttonbackgroundcolor,
            ),
            label: Text(
              'From Contacts',
              style: TextStyle(
                color: AppColor.buttonbackgroundcolor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildThankYouToField() {
    return InkWell(
      onTap: _showPeerPicker,
      child: IgnorePointer(
        child: _buildTextField(
          controller: _thankYouToController,
          label: 'Thank You To (Recipient Peer) *',
          hint: 'Select peer from circle',
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Please select recipient peer'
              : null,
          suffixIcon: Icon(
            Icons.arrow_drop_down,
            color: AppColor.iconSecondary,
          ),
        ),
      ),
    );
  }

  // Widget _buildDatePickerField() {
  //   final text = _selectedDate == null ? '' : DateFormat('dd/MM/yyyy').format(_selectedDate!);
  //   final controller = TextEditingController(text: text);

  //   return InkWell(
  //     onTap: _selectDate,
  //     child: IgnorePointer(
  //       child: _buildTextField(
  //         controller: controller,
  //         label: 'Referral Date *',
  //         hint: 'Select date',
  //         validator: (_) => _selectedDate == null ? 'Please select referral date' : null,
  //         suffixIcon: Icon(Icons.calendar_today, size: 20, color: AppColor.iconSecondary),
  //       ),
  //     ),
  //   );
  // }

  Widget _buildReferralTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Referral Type *',
          style: AppTypography.bodySmall.bold.withColor(AppColor.textPrimary),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _selectedReferralType,
          items: _referralTypes.map((type) {
            final label = type
                .replaceAll('_', ' ')
                .split(' ')
                .map(
                  (w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1),
                )
                .join(' ');
            return DropdownMenuItem(
              value: type,
              child: Text(label, style: AppTypography.body),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedReferralType = val),
          validator: (val) =>
              val == null ? 'Please select referral type' : null,
          decoration: _inputDecoration('Select Referral Type'),
        ),
      ],
    );
  }

  Widget _buildHotValueSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hot Value (Rating 1-5) *',
          style: AppTypography.bodySmall.bold.withColor(AppColor.textPrimary),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: _hotValues.map((val) {
            final isSelected = _hotValue == val;
            return GestureDetector(
              onTap: () => setState(() => _hotValue = val),
              child: Container(
                width: 50,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColor.buttonbackgroundcolor
                      : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? AppColor.buttonbackgroundcolor
                        : Colors.grey.shade300,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '$val',
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColor.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.bold.withColor(AppColor.textPrimary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          decoration: _inputDecoration(hint, suffixIcon: suffixIcon),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint, {Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.body.withColor(
        AppColor.textSecondary.withValues(alpha: 0.6),
      ),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: AppColor.buttonbackgroundcolor,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColor.error),
      ),
    );
  }
}
