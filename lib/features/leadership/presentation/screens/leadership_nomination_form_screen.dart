import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../data/repositories/leadership_repository.dart';

class _RoleOption {
  final String key;
  final String name;
  final String belongingType;
  const _RoleOption(this.key, this.name, this.belongingType);
}

const _kRoles = [
  _RoleOption('ded', 'District Executive Director (DED)', 'district'),
  _RoleOption('eed', 'Ecosystem Executive Director (EED)', 'ecosystem'),
  _RoleOption('industry_director', 'Industry Director', 'industry'),
  _RoleOption('circle_director', 'Circle Director', 'circle'),
  _RoleOption('chair', 'Circle Chair', 'circle'),
  _RoleOption('vice_chair', 'Circle Vice Chair', 'circle'),
  _RoleOption('circle_leader', 'Circle Leader', 'circle'),
  _RoleOption('circle_founder', 'Circle Founder', 'circle'),
  _RoleOption('secretary', 'Circle Secretary', 'circle'),
  _RoleOption('committee_leader', 'Committee Leader', 'committee'),
];

const _kCommittees = {
  'business-growth': 'Business Growth Committee',
  'membership-growth': 'Membership Growth Committee',
  'events-impacts': 'Events & Impacts Committee',
  'ethics-governance': 'Ethics & Governance Committee',
};

const _kHoursOptions = [
  '5-10 hours/week',
  '10-15 hours/week',
  '15-20 hours/week',
  '20+ hours/week',
];

class LeadershipNominationFormScreen extends StatefulWidget {
  final String? campaignId;

  const LeadershipNominationFormScreen({super.key, this.campaignId});

  @override
  State<LeadershipNominationFormScreen> createState() =>
      _LeadershipNominationFormScreenState();
}

class _LeadershipNominationFormScreenState
    extends State<LeadershipNominationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repo = LeadershipRepository();

  _RoleOption _selectedRole = _kRoles.first;
  String? _selectedCommitteeKey;
  final _belongingNameCtrl = TextEditingController();

  final _cityCtrl = TextEditingController();
  String? _selectedCityId;
  List<Map<String, dynamic>> _citySuggestions = [];
  Timer? _cityDebounce;

  // Section 2: Profile
  final _fullNameCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _designationCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _linkedinCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  String _photoUrl = '';
  final Map<String, String> _initialProfile = {};

  // Section 3: Nomination Details
  final _sinceCtrl = TextEditingController();
  final _statementCtrl = TextEditingController();
  final _whyRoleCtrl = TextEditingController();
  final _visionCtrl = TextEditingController();
  String _hoursPerWeek = '10-15 hours/week';
  bool? _otherNetworkInvolvement;
  final _otherNetworkDetailsCtrl = TextEditingController();
  final _videoUrlCtrl = TextEditingController();

  // Section 4: Declarations
  bool _decTruthful = false;
  bool _decCodeOfConduct = false;
  bool _decPublicProfile = false;
  bool _decJuryContact = false;

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileBloc>().state.profile;
    if (profile != null) {
      _fullNameCtrl.text = profile.displayName;
      _companyCtrl.text = profile.companyName ?? '';
      _designationCtrl.text = profile.designation ?? '';
      _industryCtrl.text =
          profile.categories.isNotEmpty ? profile.categories.first.name : '';
      _emailCtrl.text = profile.email ?? '';
      _mobileCtrl.text = profile.phone ?? '';
      _photoUrl = profile.profilePhotoUrl ?? '';
      _initialProfile.addAll({
        'full_name': _fullNameCtrl.text,
        'company_name': _companyCtrl.text,
        'designation': _designationCtrl.text,
        'industry': _industryCtrl.text,
        'email': _emailCtrl.text,
        'mobile': _mobileCtrl.text,
        'linkedin': _linkedinCtrl.text,
        'website': _websiteCtrl.text,
      });
    }
  }

  @override
  void dispose() {
    _cityDebounce?.cancel();
    _belongingNameCtrl.dispose();
    _cityCtrl.dispose();
    _fullNameCtrl.dispose();
    _companyCtrl.dispose();
    _designationCtrl.dispose();
    _industryCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _linkedinCtrl.dispose();
    _websiteCtrl.dispose();
    _sinceCtrl.dispose();
    _statementCtrl.dispose();
    _whyRoleCtrl.dispose();
    _visionCtrl.dispose();
    _otherNetworkDetailsCtrl.dispose();
    _videoUrlCtrl.dispose();
    super.dispose();
  }

  void _onCityChanged(String q) {
    _selectedCityId = null;
    _cityDebounce?.cancel();
    if (q.trim().length < 2) {
      setState(() => _citySuggestions = []);
      return;
    }
    _cityDebounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final list = await _repo.searchCities(q.trim());
        if (mounted) setState(() => _citySuggestions = list);
      } catch (_) {}
    });
  }

  int _wordCount(String text) =>
      text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _submitting) return;
    if (_otherNetworkInvolvement == null) {
      AppSnackBar.showError(context, 'Please select Yes or No for other network involvement.');
      return;
    }

    final profileChanges = <String>[];
    final currentProfile = {
      'full_name': _fullNameCtrl.text.trim(),
      'company_name': _companyCtrl.text.trim(),
      'designation': _designationCtrl.text.trim(),
      'industry': _industryCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'mobile': _mobileCtrl.text.trim(),
      'linkedin': _linkedinCtrl.text.trim(),
      'website': _websiteCtrl.text.trim(),
    };
    currentProfile.forEach((k, v) {
      if ((_initialProfile[k] ?? '') != v) profileChanges.add(k);
    });

    final belongingId = _selectedRole.belongingType == 'committee'
        ? (_selectedCommitteeKey ?? '')
        : '';
    final belongingName = _selectedRole.belongingType == 'committee'
        ? (_kCommittees[_selectedCommitteeKey] ?? '')
        : _belongingNameCtrl.text.trim();

    setState(() => _submitting = true);
    try {
      final res = await _repo.submitNomination({
        if (widget.campaignId != null && widget.campaignId!.isNotEmpty)
          'campaign_id': widget.campaignId,
        'scope_id': null,
        'applied_role': _selectedRole.key,
        'role_name': _selectedRole.name,
        'belonging_type': _selectedRole.belongingType,
        'belonging_id': belongingId,
        'belonging_name': belongingName,
        'city_name': _cityCtrl.text.trim(),
        if (_selectedCityId != null) 'city_id': _selectedCityId,
        'industry': _industryCtrl.text.trim(),
        'website': _websiteCtrl.text.trim(),
        'since': _sinceCtrl.text.trim(),
        'video_url': _videoUrlCtrl.text.trim(),
        'leadership_statement': _statementCtrl.text.trim(),
        'why_role': _whyRoleCtrl.text.trim(),
        'vision_12_months': _visionCtrl.text.trim(),
        'hours_per_week': _hoursPerWeek,
        'other_network_involvement': _otherNetworkInvolvement,
        'other_network_details': _otherNetworkDetailsCtrl.text.trim(),
        'profile_changes': profileChanges,
        'profile': {
          ...currentProfile,
          'city': _cityCtrl.text.trim(),
          if (_photoUrl.isNotEmpty) 'photo_url': _photoUrl,
        },
        'answers': {
          'applied_role': _selectedRole.key,
          'leadership_statement': _statementCtrl.text.trim(),
          'why_role': _whyRoleCtrl.text.trim(),
          'vision_12_months': _visionCtrl.text.trim(),
          'hours_per_week': _hoursPerWeek,
        },
        'declarations': {
          'dec_truthful_information': true,
          'dec_code_of_conduct_no_incentives': true,
          'dec_public_profile_consent': true,
          'dec_jury_contact_consent': true,
          'dec_code_of_conduct': true,
        },
      });
      if (!mounted) return;
      final data = res['data'] is Map ? res['data'] as Map : const {};
      final appNo = (data['application_number'] ?? '').toString();
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Nomination Submitted'),
          content: Text(
            appNo.isNotEmpty
                ? 'Your nomination ($appNo) has been submitted for review.'
                : 'Your nomination has been submitted for review.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        String msg = 'Unable to submit nomination. Please try again.';
        try {
          final dynamic err = e;
          final data = err.response?.data;
          if (data is Map && data['message'] != null) {
            msg = data['message'].toString();
          }
        } catch (_) {}
        AppSnackBar.showError(context, msg);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppCommonBar(title: 'Leadership Nomination', showBack: true),
      body: SafeArea(
        top: false,
        child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionTitle('Identify & Target Role'),
            _pickerField(
              label: 'Target Leadership Role *',
              value: _selectedRole.name,
              onTap: () => _showPickerSheet<_RoleOption>(
                title: 'Select Target Leadership Role',
                items: _kRoles,
                labelOf: (r) => r.name,
                selected: _selectedRole,
                onSelected: (r) => setState(() => _selectedRole = r),
              ),
            ),
            const SizedBox(height: 12),
            if (_selectedRole.belongingType == 'industry') ...[
              _field(_belongingNameCtrl, 'Industry Vertical *', required: true),
            ] else if (_selectedRole.belongingType == 'committee') ...[
              _pickerField(
                label: 'Committee *',
                value: _selectedCommitteeKey != null
                    ? (_kCommittees[_selectedCommitteeKey] ?? '')
                    : '',
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Committee is required' : null,
                onTap: () => _showPickerSheet<String>(
                  title: 'Select Committee',
                  items: _kCommittees.keys.toList(),
                  labelOf: (k) => _kCommittees[k] ?? k,
                  selected: _selectedCommitteeKey,
                  onSelected: (k) => setState(() => _selectedCommitteeKey = k),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _cityCtrl,
              onChanged: _onCityChanged,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Target City / District is required' : null,
              decoration: _dec('Target City / District *',
                  hint: 'Type to search City, District, State or Country...'),
            ),
            if (_citySuggestions.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4, bottom: 8),
                constraints: const BoxConstraints(maxHeight: 220),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: _citySuggestions.take(20).map((c) {
                    final label = (c['label'] ??
                            c['name'] ??
                            c['city_name'] ??
                            c['display_name'] ??
                            c['city'] ??
                            '')
                        .toString();
                    return ListTile(
                      dense: true,
                      title: Text(label),
                      onTap: () {
                        setState(() {
                          _cityCtrl.text = label;
                          _selectedCityId = (c['id'] ?? '').toString();
                          _citySuggestions = [];
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 18),
            _sectionTitle('Your Profile'),
            _field(_fullNameCtrl, 'Full Name *', required: true),
            _field(_companyCtrl, 'Company Name *', required: true),
            _field(_designationCtrl, 'Designation *', required: true),
            _field(_industryCtrl, 'Industry *', required: true),
            _field(_emailCtrl, 'Email Address *', required: true, keyboardType: TextInputType.emailAddress),
            _field(_mobileCtrl, 'Mobile Number *', required: true, keyboardType: TextInputType.phone),
            _field(_linkedinCtrl, 'LinkedIn Profile (Optional)', keyboardType: TextInputType.url),
            _field(_websiteCtrl, 'Company Website (Optional)', keyboardType: TextInputType.url),

            const SizedBox(height: 10),
            _sectionTitle('Nomination Details'),
            _field(_sinceCtrl, 'Years in business / experience (e.g. 12 years)'),
            TextFormField(
              controller: _statementCtrl,
              validator: (v) {
                final wc = _wordCount(v ?? '');
                if (wc < 1 || wc > 20) return 'Required (1–20 words)';
                return null;
              },
              decoration: _dec('One-line leadership statement *',
                  hint: 'Scaling collaborative peer ecosystems...'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _whyRoleCtrl,
              maxLines: 3,
              validator: (v) => _wordCount(v ?? '') > 150 ? 'Max 150 words' : null,
              decoration: _dec('Why do you want this role? (Max 150 words)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _visionCtrl,
              maxLines: 4,
              validator: (v) {
                final wc = _wordCount(v ?? '');
                if (wc < 1 || wc > 150) return 'Required (1–150 words)';
                return null;
              },
              decoration: _dec('What will you build in the first 12 months? *'),
            ),
            const SizedBox(height: 12),
            _pickerField(
              label: 'Hours per week you can commit *',
              value: _hoursPerWeek,
              onTap: () => _showPickerSheet<String>(
                title: 'Hours Per Week',
                items: _kHoursOptions,
                labelOf: (h) => h,
                selected: _hoursPerWeek,
                onSelected: (h) => setState(() => _hoursPerWeek = h),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Any role in another business network or association? *',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                Radio<bool>(
                  value: true,
                  groupValue: _otherNetworkInvolvement,
                  onChanged: (v) => setState(() => _otherNetworkInvolvement = v),
                ),
                const Text('Yes'),
                const SizedBox(width: 16),
                Radio<bool>(
                  value: false,
                  groupValue: _otherNetworkInvolvement,
                  onChanged: (v) => setState(() => _otherNetworkInvolvement = v),
                ),
                const Text('No'),
              ],
            ),
            if (_otherNetworkInvolvement == true)
              _field(
                _otherNetworkDetailsCtrl,
                'Specify network names, roles held & active terms *',
                maxLines: 2,
                required: true,
              ),
            _field(_videoUrlCtrl, 'Optional 60-second intro video URL', keyboardType: TextInputType.url),

            const SizedBox(height: 10),
            _sectionTitle('Declarations'),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColor.primaryBlue.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.2)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'By submitting, you accept the following:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text('• All information and statements submitted are accurate, verifiable, and true.', style: TextStyle(fontSize: 12.5)),
                  SizedBox(height: 4),
                  Text('• You agree to abide by the Peers Global Code of Conduct (no incentives).', style: TextStyle(fontSize: 12.5)),
                  SizedBox(height: 4),
                  Text('• You consent to your public profile being displayed for leadership selection.', style: TextStyle(fontSize: 12.5)),
                  SizedBox(height: 4),
                  Text('• You consent to being contacted by the Jury / Leadership committee.', style: TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Submit Nomination'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
        ),
      ),
    );
  }

  Widget _pickerField({
    required String label,
    required String value,
    required VoidCallback onTap,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      key: ValueKey('$label-$value'),
      initialValue: value,
      readOnly: true,
      onTap: onTap,
      validator: validator,
      decoration: _dec(label).copyWith(
        suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
      ),
    );
  }

  Future<void> _showPickerSheet<T>({
    required String title,
    required List<T> items,
    required String Function(T) labelOf,
    required T? selected,
    required ValueChanged<T> onSelected,
  }) {
    return showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final item = items[i];
                  final isSel = item == selected;
                  return ListTile(
                    title: Text(labelOf(item)),
                    trailing: isSel
                        ? const Icon(Icons.check_rounded, color: AppColor.primaryBlue)
                        : null,
                    onTap: () {
                      onSelected(item);
                      Navigator.of(ctx).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
      );

  InputDecoration _dec(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _field(
    TextEditingController ctrl,
    String label, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: required
            ? (v) => (v == null || v.trim().isEmpty) ? '$label is required' : null
            : null,
        decoration: _dec(label),
      ),
    );
  }
}
