import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/services/recommend_peer_history_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/widgets/contact_search_bottom_sheet.dart';

/// Recommend A Peer form – same design as Leadership Interest.
/// Submits to https://peersunity.com/api/v1/forms/recommend-peer
class RecommendPeerFormScreen extends StatefulWidget {
  final String? initialCategory;
  final int? initialCategoryId;
  final String? initialCircleId;
  final String? initialCircleName;

  const RecommendPeerFormScreen({
    super.key,
    this.initialCategory,
    this.initialCategoryId,
    this.initialCircleId,
    this.initialCircleName,
  });

  @override
  State<RecommendPeerFormScreen> createState() =>
      _RecommendPeerFormScreenState();
}

class _RecommendPeerFormScreenState extends State<RecommendPeerFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _peerNameController = TextEditingController();
  final _peerMobileController = TextEditingController();
  final _peerEmailController = TextEditingController();
  final _peerCityCountryController = TextEditingController();
  final _peerBusinessController = TextEditingController();
  final _peerCategoryController = TextEditingController();
  final _whyValuableController = TextEditingController();
  final _noteController = TextEditingController();
  String? _peerIndustry;
  String? _howWellKnown;
  bool? _isAware;

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null &&
        widget.initialCategory!.trim().isNotEmpty) {
      _peerCategoryController.text = widget.initialCategory!.trim();
    }
  }

  void _pickContact() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ContactSearchBottomSheet(
        onContactSelected: (contact) {
          setState(() {
            _peerNameController.text = contact.displayName;
            _peerMobileController.text = contact.phone;
            if (contact.email != null) {
              _peerEmailController.text = contact.email!;
            }
          });
        },
      ),
    );
  }

  static const List<Map<String, String>> _industryOptions = [
    {'value': 'IT Services', 'label': 'IT Services'},
    {'value': 'Healthcare', 'label': 'Healthcare'},
    {'value': 'Finance', 'label': 'Finance'},
    {'value': 'Education', 'label': 'Education'},
    {'value': 'Manufacturing', 'label': 'Manufacturing'},
    {'value': 'Retail', 'label': 'Retail'},
    {'value': 'Consulting', 'label': 'Consulting'},
    {'value': 'Real Estate', 'label': 'Real Estate'},
    {'value': 'Other', 'label': 'Other'},
  ];

  static const List<Map<String, String>> _howWellKnownOptions = [
    {'value': 'close_friend', 'label': 'Close friend'},
    {'value': 'business_associate', 'label': 'Business associate'},
    {'value': 'client', 'label': 'Client'},
    {'value': 'community_contact', 'label': 'Community contact'},
  ];

  @override
  void dispose() {
    _peerNameController.dispose();
    _peerMobileController.dispose();
    _peerEmailController.dispose();
    _peerCityCountryController.dispose();
    _peerBusinessController.dispose();
    _peerCategoryController.dispose();
    _whyValuableController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_howWellKnown == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select how well you know this person.'),
            backgroundColor: AppColor.error,
          ),
        );
      }
      return;
    }

    if (_isAware == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please indicate if they are aware of this referral.'),
            backgroundColor: AppColor.error,
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please sign in to submit this form.'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final body = <String, dynamic>{
        'peer_name': _peerNameController.text.trim(),
        'peer_mobile': _peerMobileController.text.trim(),
        'how_well_known': _howWellKnown!,
        'is_aware': _isAware!,
      };
      final email = _peerEmailController.text.trim();
      if (email.isNotEmpty) body['peer_email'] = email;
      final cityCountry = _peerCityCountryController.text.trim();
      if (cityCountry.isNotEmpty) {
        body['peer_city'] = cityCountry;
        body['peer_city_country'] = cityCountry;
      }
      final business = _peerBusinessController.text.trim();
      if (business.isNotEmpty) body['peer_business'] = business;
      final category = _peerCategoryController.text.trim();
      if (category.isNotEmpty) {
        body['peer_category'] = category;
        body['category'] = category;
      }
      if (widget.initialCategoryId != null) {
        body['category_id'] = widget.initialCategoryId;
      }
      if (widget.initialCircleId != null &&
          widget.initialCircleId!.trim().isNotEmpty) {
        body['circle_id'] = widget.initialCircleId!.trim();
      }
      if (widget.initialCircleName != null &&
          widget.initialCircleName!.trim().isNotEmpty) {
        body['circle_name'] = widget.initialCircleName!.trim();
      }
      if (_peerIndustry != null && _peerIndustry!.isNotEmpty) {
        body['peer_industry'] = _peerIndustry;
      }
      final whyValuable = _whyValuableController.text.trim();
      if (whyValuable.isNotEmpty) body['why_valuable'] = whyValuable;
      final note = _noteController.text.trim();
      if (note.isNotEmpty) body['note'] = note;

      final response = await _apiService.post(
        '/forms/recommend-peer',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        await RecommendPeerHistoryStorage.addSubmission(body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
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
    return FormDiscardBarrier(
      hasUnsavedChanges: () =>
          _peerNameController.text.trim().isNotEmpty ||
          _peerMobileController.text.trim().isNotEmpty ||
          _peerEmailController.text.trim().isNotEmpty ||
          _peerCityCountryController.text.trim().isNotEmpty ||
          _peerBusinessController.text.trim().isNotEmpty ||
          (_peerCategoryController.text.trim().isNotEmpty &&
              _peerCategoryController.text.trim() !=
                  (widget.initialCategory?.trim() ?? '')) ||
          _whyValuableController.text.trim().isNotEmpty ||
          _noteController.text.trim().isNotEmpty ||
          _peerIndustry != null ||
          _howWellKnown != null ||
          _isAware != null,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: Text('Recommend A Peer'),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(
                Icons.history_rounded,
                color: AppColor.textPrimary,
                size: 22,
              ),
              tooltip: 'We keep your applications safe.',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RecommendPeerHistoryScreen(),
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
                if (widget.initialCircleName != null ||
                    widget.initialCategory != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.hub_outlined,
                            color: AppColor.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.initialCircleName != null)
                                Text(
                                  widget.initialCircleName!,
                                  style: AppTypography.title.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColor.textPrimary,
                                  ),
                                ),
                              if (widget.initialCategory != null)
                                Text(
                                  'Open Category: ${widget.initialCategory}',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColor.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _sectionCard(
                  title: 'Who are you referring? *',
                  child: _input(
                    controller: _peerNameController,
                    label: 'Friend\'s Full Name',
                    hint: 'Enter full name',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter friend\'s name'
                        : null,
                    suffixIcon: IconButton(
                      icon: Icon(Icons.contact_phone_rounded, color: AppColor.primary),
                      tooltip: 'Select from Contacts',
                      onPressed: _pickContact,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Friend\'s Mobile Number *',
                  subtitle: 'WhatsApp preferred',
                  child: _input(
                    controller: _peerMobileController,
                    label: 'Mobile number',
                    hint: '10-digit number',
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter mobile number';
                      }
                      final digitsOnly =
                          v.trim().replaceAll(RegExp(r'[^\d]'), '');
                      if (digitsOnly.length < 7 || digitsOnly.length > 15) {
                        return 'Please enter a valid mobile number';
                      }
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(Icons.contact_phone_rounded, color: AppColor.primary),
                      tooltip: 'Select from Contacts',
                      onPressed: _pickContact,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Friend\'s Email ID',
                  subtitle: 'Optional',
                  child: _input(
                    controller: _peerEmailController,
                    label: 'Email (Optional)',
                    hint: 'e.g. friend@example.com',
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Friend\'s City & Country',
                  subtitle: 'Optional',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('City & Country', style: AppTypography.inputLabel),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _peerCityCountryController,
                        readOnly: true,
                        decoration: _decoration(hint: 'Select city & country'),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => CitySearchBottomSheet(
                              onCitySelected: (city, countryName) {
                                _peerCityCountryController.text =
                                    '${city.name}, $countryName';
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Category',
                  subtitle: widget.initialCategory != null
                      ? 'Recommending for this open category'
                      : 'Optional',
                  child: _input(
                    controller: _peerCategoryController,
                    label: 'Category / Domain',
                    hint: 'e.g. Architect, Real Estate Consultant, etc.',
                    readOnly: widget.initialCategory != null &&
                        widget.initialCategory!.trim().isNotEmpty,
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Friend\'s Business / Profession',
                  subtitle: 'Optional',
                  child: _input(
                    controller: _peerBusinessController,
                    label: 'Business / Profession (Optional)',
                    hint: 'e.g. Software Engineer',
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Friend\'s Industry / Domain',
                  subtitle: 'Optional',
                  child: DropdownButtonFormField<String>(
                    initialValue: _peerIndustry,
                    dropdownColor: Colors.white,
                    style: AppTypography.body.withColor(AppColor.textPrimary),
                    decoration: _decoration(hint: 'Select industry'),
                    items: _industryOptions
                        .map(
                          (o) => DropdownMenuItem<String>(
                            value: o['value']!,
                            child: Text(
                              o['label']!,
                              style: AppTypography.body.withColor(
                                AppColor.textPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _peerIndustry = v),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title:
                      'Why do you think ${AppEnvironment.product == Product.fampreneur ? 'Fempreneur' : (AppEnvironment.product == Product.greenpreneur ? 'Greenpreneur' : 'Peers Global')} will be valuable for them?',
                  subtitle: 'Optional',
                  child: TextFormField(
                    controller: _whyValuableController,
                    maxLines: 2,
                    decoration: _decoration(hint: 'Share your thoughts'),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'How well do you know this person? *',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _howWellKnownOptions.map((o) {
                      final value = o['value']!;
                      return _chip(
                        label: o['label']!,
                        selected: _howWellKnown == value,
                        onTap: () => setState(() => _howWellKnown = value),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Are they aware that you are referring them? *',
                  child: Row(
                    children: [
                      Expanded(
                        child: _choiceRow(
                          selected: _isAware == true,
                          label: 'Yes',
                          onTap: () => setState(() => _isAware = true),
                          centerLabel: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _choiceRow(
                          selected: _isAware == false,
                          label: 'Not yet',
                          onTap: () => setState(() => _isAware = false),
                          centerLabel: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Any note for the ${AppEnvironment.product == Product.fampreneur ? 'Fempreneur' : (AppEnvironment.product == Product.greenpreneur ? 'Greenpreneur' : 'Peers Global')} team?',
                  subtitle: 'Optional',
                  child: TextFormField(
                    controller: _noteController,
                    maxLines: 3,
                    decoration: _decoration(
                      hint: 'Any note you\'d like to share',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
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
                        : Text('Submit', style: AppTypography.button),
                  ),
                ),
              ],
            ),
          ),
        ),
        // bottomNavigationBar: BottomNavBar(
        //   currentIndex: 0,
        //   onTap: (index) {
        //     switch (index) {
        //       case 0:
        //         Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
        //         break;
        //       case 1:
        //         Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MyConnectionsScreen()));
        //         break;
        //       case 2:
        //         showActivitiesBottomSheet(context);
        //         break;
        //       case 3:
        //         Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MyActivityScreen()));
        //         break;
        //       case 4:
        //         Navigator.pushReplacement(
        //           context,
        //           MaterialPageRoute(
        //             builder: (context) => const HighlightsScreen(),
        //           ),
        //         );
        //         break;
        //     }
        //   },
        // ),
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
          Text(title, style: AppTypography.cardTitle),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle, style: AppTypography.caption),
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
            mainAxisAlignment: centerLabel
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 22,
                color: selected ? AppColor.primary : AppColor.textTertiary,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: selected
                    ? AppTypography.listTitle.withColor(AppColor.textPrimary)
                    : AppTypography.body.withColor(AppColor.textPrimary),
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
            style: selected
                ? AppTypography.label.withColor(AppColor.primary)
                : AppTypography.bodyMedium.withColor(AppColor.textPrimary),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.inputHint,
      filled: true,
      fillColor: AppColor.inputBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: AppColor.inputBorderFocused,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.error),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    Widget? suffixIcon,
    bool readOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.inputLabel),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          decoration: _decoration(hint: hint).copyWith(suffixIcon: suffixIcon),
          validator: validator,
        ),
      ],
    );
  }
}
