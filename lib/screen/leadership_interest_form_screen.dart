import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/leadership_form_history_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/services/leader_form_history_storage.dart';

/// Leadership Interest form – clean, card-based layout.
/// Submits to https://peersunity.com/api/v1/forms/leader-interest
class LeadershipInterestFormScreen extends StatefulWidget {
  const LeadershipInterestFormScreen({super.key});

  @override
  State<LeadershipInterestFormScreen> createState() =>
      _LeadershipInterestFormScreenState();
}

class _LeadershipInterestFormScreenState
    extends State<LeadershipInterestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  String _applyingFor = 'myself';
  final _referredNameController = TextEditingController();
  final _referredMobileController = TextEditingController();
  String? _selectedLeadershipRole; // single role from dropdown
  final _contributeCityController = TextEditingController();
  final _primaryDomainController = TextEditingController();
  final _whyInterestedController = TextEditingController();
  final _messageController = TextEditingController();
  String? _excitement;
  String? _ownership;
  String? _timeCommitment;
  bool? _hasLedBefore;

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  static const List<Map<String, String>> _leadershipRoles = [
    {'code': 'DED', 'label': 'District Executive Director (DED)'},
    {'code': 'ID', 'label': 'Industry Director (ID)'},
    {'code': 'CF', 'label': 'Circle Founder (CF)'},
    {'code': 'CD', 'label': 'Circle Director (CD)'},
    {'code': 'CC', 'label': 'Circle Chair / Vice Chair / Secretary'},
    {'code': 'RSL', 'label': 'Regional / State Leadership'},
    {'code': 'GLT', 'label': 'Global Leadership Team'},
  ];

  static const List<Map<String, String>> _excitementOptions = [
    {'value': 'building_people', 'label': 'Building people & community'},
    {'value': 'business_collaboration', 'label': 'Business collaboration'},
    {'value': 'leadership_growth', 'label': 'Leadership growth'},
    {'value': 'visibility_recognition', 'label': 'Visibility & recognition'},
  ];

  static const List<Map<String, String>> _ownershipOptions = [
    {'value': 'yes', 'label': 'Yes'},
    {'value': 'yes_with_guidance', 'label': 'Yes, with guidance'},
    {'value': 'not_sure', 'label': 'Not sure yet'},
  ];

  static const List<Map<String, String>> _timeOptions = [
    {'value': '4_6_hours', 'label': '4–6 hours'},
    {'value': '6_10_hours', 'label': '6–10 hours'},
    {'value': '10_plus_hours', 'label': '10+ hours'},
  ];

  @override
  void dispose() {
    _referredNameController.dispose();
    _referredMobileController.dispose();
    _contributeCityController.dispose();
    _primaryDomainController.dispose();
    _whyInterestedController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please sign in to submit this form.'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final Map<String, dynamic> body;

      if (_applyingFor == 'referring_friend') {
        body = {
          'applying_for': 'referring_friend',
          'referred_name': _referredNameController.text.trim(),
          'referred_mobile': _referredMobileController.text.trim(),
        };
      } else {
        if (_selectedLeadershipRole == null ||
            _excitement == null ||
            _ownership == null ||
            _timeCommitment == null ||
            _hasLedBefore == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please complete all required fields.'),
                backgroundColor: AppColor.error,
              ),
            );
          }
          setState(() => _isLoading = false);
          return;
        }
        body = {
          'applying_for': 'myself',
          'leadership_roles': [_selectedLeadershipRole!],
          'contribute_city': _contributeCityController.text.trim(),
          'primary_domain': _primaryDomainController.text.trim(),
          'why_interested': _whyInterestedController.text.trim(),
          'excitement': _excitement!,
          'ownership': _ownership!,
          'time_commitment': _timeCommitment!,
          'has_led_before': _hasLedBefore!,
          if (_messageController.text.trim().isNotEmpty)
            'message': _messageController.text.trim(),
        };
      }

      final response = await _apiService.post(
        '/forms/leader-interest',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        await LeaderFormHistoryStorage.addSubmission(body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Submitted successfully!'),
              backgroundColor: AppColor.success,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        final data = jsonDecode(response.body);
        final msg = data['message'] ?? data['error'] ?? 'Failed to submit.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: AppColor.error),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColor.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColor.background,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              size: 20, color: AppColor.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Leadership Interest',
          style: TextStyle(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, color: AppColor.textPrimary, size: 22),
            tooltip: 'We keep your applications safe.',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LeadershipFormHistoryScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // —— Applying for ——
              _sectionCard(
                title: 'Are you applying for',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _choiceRow(
                      selected: _applyingFor == 'myself',
                      label: 'Myself',
                      onTap: () => setState(() => _applyingFor = 'myself'),
                    ),
                    const SizedBox(height: 10),
                    _choiceRow(
                      selected: _applyingFor == 'referring_friend',
                      label: 'Referring a friend / connection',
                      onTap: () =>
                          setState(() => _applyingFor = 'referring_friend'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_applyingFor == 'referring_friend') ...[
                _sectionCard(
                  title: 'Person you\'re referring',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _input(
                        controller: _referredNameController,
                        label: 'Full name',
                        hint: 'Enter name',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter name'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _input(
                        controller: _referredMobileController,
                        label: 'Mobile number',
                        hint: '10-digit number',
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter mobile';
                          if (v.trim().length < 10) return 'Valid 10-digit number';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],

              if (_applyingFor == 'myself') ...[
                _sectionCard(
                  title: 'Leadership role',
                  child: DropdownButtonFormField<String>(
                    value: _selectedLeadershipRole,
                    dropdownColor: Colors.white,
                    style: const TextStyle(
                      color: AppColor.textPrimary,
                      fontSize: 14,
                    ),
                    decoration: _decoration(hint: 'Select role'),
                    items: _leadershipRoles
                        .map((r) => DropdownMenuItem<String>(
                              value: r['code']!,
                              child: Text(
                                r['label']!,
                                style: const TextStyle(
                                  color: AppColor.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _selectedLeadershipRole = v),
                    validator: (v) =>
                        v == null ? 'Select a leadership role' : null,
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Location & domain',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _input(
                        controller: _contributeCityController,
                        label: 'City / region you want to contribute to',
                        hint: 'e.g. Ahmedabad, Mumbai',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter city or region'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _input(
                        controller: _primaryDomainController,
                        label: 'Industry or domain',
                        hint: 'e.g. IT Services, Healthcare',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter industry or domain'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Why leadership at Peers Global?',
                  subtitle: '2–3 lines',
                  child: TextFormField(
                    controller: _whyInterestedController,
                    maxLines: 3,
                    decoration: _decoration(hint: 'Share your motivation'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty)
                            ? 'Please share your reason'
                            : null,
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'What excites you most?',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _excitementOptions.map((e) {
                      final value = e['value']!;
                      return _chip(
                        label: e['label']!,
                        selected: _excitement == value,
                        onTap: () => setState(() => _excitement = value),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Ownership of responsibilities',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _ownershipOptions.map((o) {
                      final value = o['value']!;
                      return _chip(
                        label: o['label']!,
                        selected: _ownership == value,
                        onTap: () => setState(() => _ownership = value),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Time you can commit per month',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _timeOptions.map((t) {
                      final value = t['value']!;
                      return _chip(
                        label: t['label']!,
                        selected: _timeCommitment == value,
                        onTap: () => setState(() => _timeCommitment = value),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Led a team or community before?',
                  child: Row(
                    children: [
                      Expanded(
                        child: _choiceRow(
                          selected: _hasLedBefore == true,
                          label: 'Yes',
                          onTap: () => setState(() => _hasLedBefore = true),
                          centerLabel: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _choiceRow(
                          selected: _hasLedBefore == false,
                          label: 'No',
                          onTap: () => setState(() => _hasLedBefore = false),
                          centerLabel: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _sectionCard(
                  title: 'Message to leadership (optional)',
                  child: TextFormField(
                    controller: _messageController,
                    maxLines: 3,
                    decoration: _decoration(hint: 'Any note you\'d like to share'),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // Submit
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColor.buttonPrimary,
                    foregroundColor: AppColor.textOnPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          switch (index) {
            case 0:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
              break;
            case 1:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => const MyConnectionsScreen()),
              );
              break;
            case 2:
              showActivitiesBottomSheet(context);
              break;
            case 3:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (context) => const MyActivityScreen()),
              );
              break;
            case 4:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
              break;
          }
        },
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    String? subtitle,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColor.textHeading,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: AppColor.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _choiceRow({
    required bool selected,
    required String label,
    required VoidCallback onTap,
    bool centerLabel = false,
  }) {
    return Material(
      color: selected
          ? AppColor.primaryUltraLight
          : AppColor.backgroundSecondary,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColor.primary : AppColor.borderLight,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment:
                centerLabel ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 22,
                color: selected ? AppColor.primary : AppColor.textTertiary,
              ),
              const SizedBox(width: 12),
              centerLabel
                  ? Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColor.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w500 : FontWeight.normal,
                      ),
                    )
                  : Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColor.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w500 : FontWeight.normal,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? AppColor.primaryUltraLight
          : AppColor.backgroundSecondary,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColor.primary : AppColor.borderLight,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: selected ? AppColor.primary : AppColor.textPrimary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dropdownLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColor.textPrimary,
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColor.inputPlaceholder, fontSize: 14),
      filled: true,
      fillColor: AppColor.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.inputBorderFocused, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColor.error),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _dropdownLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: _decoration(hint: hint),
          validator: validator,
        ),
      ],
    );
  }
}
