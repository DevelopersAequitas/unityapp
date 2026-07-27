import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
import 'package:unity/services/register_visitor_history_storage.dart';
import 'package:intl/intl.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/city_search_bottom_sheet.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';

/// Register A Visitor form – same design as Recommend A Peer (no numbers in titles).
/// Submits to https://peersunity.com/api/v1/forms/register-visitor
class RegisterVisitorFormScreen extends StatefulWidget {
  const RegisterVisitorFormScreen({super.key});

  @override
  State<RegisterVisitorFormScreen> createState() =>
      _RegisterVisitorFormScreenState();
}

class _RegisterVisitorFormScreenState extends State<RegisterVisitorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _eventNameController = TextEditingController();
  final _visitorFullNameController = TextEditingController();
  final _visitorMobileController = TextEditingController();
  final _visitorEmailController = TextEditingController();
  final _visitorCityController = TextEditingController();
  final _visitorBusinessController = TextEditingController();
  final _noteController = TextEditingController();
  String? _howKnown = 'friend';
  String _eventType = 'physical';
  DateTime? _eventDate;

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  void dispose() {
    _eventNameController.dispose();
    _visitorFullNameController.dispose();
    _visitorMobileController.dispose();
    _visitorEmailController.dispose();
    _visitorCityController.dispose();
    _visitorBusinessController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickEventDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? now,
      firstDate: now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) setState(() => _eventDate = picked);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_eventDate == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please select event date.'),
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
        'event_type': _eventType,
        'event_name': _eventNameController.text.trim(),
        'event_date': DateFormat('yyyy-MM-dd').format(_eventDate!),
        'visitor_full_name': _visitorFullNameController.text.trim(),
        'visitor_mobile': _visitorMobileController.text.trim(),
        'visitor_email': _visitorEmailController.text.trim(),
        'how_known': (_howKnown ?? 'friend').trim(),
      };
      final city = _visitorCityController.text.trim();
      if (city.isNotEmpty) body['visitor_city'] = city;
      final business = _visitorBusinessController.text.trim();
      if (business.isNotEmpty) body['visitor_business'] = business;
      final note = _noteController.text.trim();
      if (note.isNotEmpty) {
        body['note'] = note;
      }

      final response = await _apiService.post(
        '/forms/register-visitor',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        await RegisterVisitorHistoryStorage.addSubmission(body);
        if (mounted) {
          if (AccessControlService.isFreePeer) {
            Navigator.pop(context);
            Navigator.push(context, SubscriptionScreen.route());
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Submitted successfully!'),
                backgroundColor: AppColor.success,
              ),
            );
            Navigator.pop(context);
          }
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
          _eventNameController.text.trim().isNotEmpty ||
          _visitorFullNameController.text.trim().isNotEmpty ||
          _visitorMobileController.text.trim().isNotEmpty ||
          _visitorEmailController.text.trim().isNotEmpty ||
          _visitorCityController.text.trim().isNotEmpty ||
          _visitorBusinessController.text.trim().isNotEmpty ||
          _noteController.text.trim().isNotEmpty ||
          _eventDate != null,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: Text('Register A Visitor'),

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
                    builder: (context) => const RegisterVisitorHistoryScreen(),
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
                _sectionCard(
                  title: 'Event type',
                  child: Row(
                    children: [
                      Expanded(
                        child: _choiceRow(
                          selected: _eventType == 'physical',
                          label: 'Physical',
                          onTap: () => setState(() => _eventType = 'physical'),
                          centerLabel: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _choiceRow(
                          selected: _eventType == 'online',
                          label: 'Online',
                          onTap: () => setState(() => _eventType = 'online'),
                          centerLabel: true,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Event name',
                  child: _input(
                    controller: _eventNameController,
                    label: 'Event name',
                    hint: 'e.g. Unity Meetup',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter event name'
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Event date',
                  child: InkWell(
                    onTap: _pickEventDate,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: _decoration(
                        hint: _eventDate == null ? 'Select date' : null,
                      ),
                      child: Text(
                        _eventDate == null
                            ? 'Select date'
                            : DateFormat('MMM d, y').format(_eventDate!),
                        style: _eventDate == null
                            ? AppTypography.inputHint
                            : AppTypography.body.withColor(
                                AppColor.textPrimary,
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Visitor full name',
                  child: _input(
                    controller: _visitorFullNameController,
                    label: 'Full name',
                    hint: 'Enter visitor full name',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter full name'
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Visitor mobile number',
                  subtitle: 'WhatsApp preferred',
                  child: _input(
                    controller: _visitorMobileController,
                    label: 'Mobile number',
                    hint: '10-digit number',
                    keyboardType: TextInputType.phone,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Enter mobile';
                      if (v.trim().length < 10) return 'Valid 10-digit number';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Visitor email',
                  child: _input(
                    controller: _visitorEmailController,
                    label: 'Email',
                    hint: 'visitor@example.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter email';
                      }
                      final value = v.trim();
                      final emailRegex = RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      );
                      if (!emailRegex.hasMatch(value)) {
                        return 'Enter valid email';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Visitor city',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('City', style: AppTypography.inputLabel),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _visitorCityController,
                        readOnly: true,
                        decoration: _decoration(hint: 'Select city'),
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => CitySearchBottomSheet(
                              onCitySelected: (city, countryName) {
                                _visitorCityController.text = city.name;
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
                  title: 'Visitor business / profession',
                  child: _input(
                    controller: _visitorBusinessController,
                    label: 'Business / Profession',
                    hint: 'e.g. Textile, IT',
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'How do you know this visitor?',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select one option',
                        style: AppTypography.caption.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _howKnown,
                        decoration: _decoration(
                          hint: 'Select how you know them',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'friend',
                            child: Text('Friend'),
                          ),
                          DropdownMenuItem(
                            value: 'family',
                            child: Text('Family'),
                          ),
                          DropdownMenuItem(
                            value: 'colleague',
                            child: Text('Colleague / Business contact'),
                          ),
                          DropdownMenuItem(
                            value: 'social_media',
                            child: Text('Social media'),
                          ),
                          DropdownMenuItem(
                            value: 'other',
                            child: Text('Other'),
                          ),
                        ],
                        onChanged: (value) => setState(() => _howKnown = value),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please select how you know this visitor';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _sectionCard(
                  title: 'Note for the Unity team',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anything we should know?',
                        style: AppTypography.caption.withColor(
                          AppColor.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _noteController,
                        maxLines: 4,
                        decoration: _decoration(
                          hint: 'e.g. Please welcome this visitor.',
                        ),
                      ),
                    ],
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
        //         Navigator.pushReplacement(
        //           context,
        //           MaterialPageRoute(builder: (context) => const HomeScreen()),
        //         );
        //         break;
        //       case 1:
        //         Navigator.pushReplacement(
        //           context,
        //           MaterialPageRoute(
        //             builder: (context) => const MyConnectionsScreen(),
        //           ),
        //         );
        //         break;
        //       case 2:
        //         showActivitiesBottomSheet(context);
        //         break;
        //       case 3:
        //         Navigator.pushReplacement(
        //           context,
        //           MaterialPageRoute(
        //             builder: (context) => const MyActivityScreen(),
        //           ),
        //         );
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
          Text(
            title,
            style: AppTypography.body.semiBold.withColor(AppColor.textHeading),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: AppTypography.caption.withColor(AppColor.textSecondary),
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
                    ? AppTypography.body.withColor(AppColor.textPrimary).medium
                    : AppTypography.body.withColor(AppColor.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: AppTypography.body.withColor(AppColor.inputPlaceholder),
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
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.inputLabel),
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
