import 'package:flutter/material.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/services/firebase_analytics_service.dart';

class ReferralReceivedFormScreen extends StatefulWidget {
  const ReferralReceivedFormScreen({super.key});

  @override
  State<ReferralReceivedFormScreen> createState() =>
      _ReferralReceivedFormScreenState();
}

class _ReferralReceivedFormScreenState
    extends State<ReferralReceivedFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _referrerNameController = TextEditingController();
  final _referredPartyController = TextEditingController();
  final _natureController = TextEditingController(text: 'Job Opportunity');
  final _dateController = TextEditingController(text: '10/27/2023');
  final _outcomesController = TextEditingController();

  String? _selectedReferralType;

  // Referral type options
  final List<String> _referralTypes = [
    'customer_referral',
    'b2b_referral',
    'b2g_referral',
    'collaborative_projects',
    'referral_partnerships',
    'vendor_referrals',
    'others',
  ];

  @override
  void initState() {
    super.initState();
    FirebaseAnalyticsService.logScreenView(screenName: 'ReferralReceivedFormScreen');
  }

  @override
  void dispose() {
    _referrerNameController.dispose();
    _referredPartyController.dispose();
    _natureController.dispose();
    _dateController.dispose();
    _outcomesController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: () => _referrerNameController.text.trim().isNotEmpty ||
          _referredPartyController.text.trim().isNotEmpty ||
          _outcomesController.text.trim().isNotEmpty ||
          _selectedReferralType != null,
      child: Scaffold(
        backgroundColor: Colors.grey.shade100,
      appBar: SharedAppBar(title: Text('Acknowledge Referral')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Referrer Information',
                style: AppTypography.title.withColor(Colors.black87),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _referrerNameController,
                label: 'Referrer\'s Name',
                hint: 'Enter referrer\'s name or ID',
              ),
              const SizedBox(height: 24),
              Text(
                'Referred Party Information',
                style: AppTypography.title.withColor(Colors.black87),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _referredPartyController,
                label: 'Referred Party\'s Name',
                hint: 'Enter the name of the person/organization',
              ),
              const SizedBox(height: 24),
              Text(
                'Referral Details',
                style: AppTypography.title.withColor(Colors.black87),
              ),
              const SizedBox(height: 16),
              _buildReferralTypeDropdown(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _dateController,
                label: 'Date Received',
                icon: Icons.calendar_today,
                readOnly: true,
                onTap: _selectDate,
              ),
              const SizedBox(height: 24),
              Text(
                'Outcomes & Actions',
                style: AppTypography.title.withColor(Colors.black87),
              ),
              const SizedBox(height: 16),
              _buildTextArea(
                controller: _outcomesController,
                label: 'Outcomes / Follow-up Actions',
                hint: 'Add notes on outcomes or next steps...',
                maxLines: 5,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.buttonbackgroundcolor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      FirebaseAnalyticsService.logButtonPress(
                        buttonId: 'confirm_referral',
                        screenName: 'ReferralReceivedFormScreen',
                      );
                      FirebaseAnalyticsService.logEvent(
                        name: 'confirm_referral_success',
                        parameters: {
                          'referrer_name': _referrerNameController.text.trim(),
                          'referral_type': _selectedReferralType ?? '',
                        },
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Referral Acknowledged Successfully!'),
                        ),
                      );
                      Navigator.pop(context);
                    }
                  },
                  child: Text('Confirm Referral', style: AppTypography.button),
                ),
              ),
            ],
          ),
        ),
      ),
      // bottomNavigationBar: BottomNavBar(
      //   currentIndex: 3,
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
      //           MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
      //         );
      //         break;
      //       case 2:
      //         Navigator.push(
      //           context,
      //           MaterialPageRoute(builder: (context) => const CreatePostScreen()),
      //         );
      //         break;
      //       case 3:
      //         Navigator.pushReplacement(
      //           context,
      //           MaterialPageRoute(builder: (context) => const MyActivityScreen()),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    IconData? icon,
    IconData? suffixIcon,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label.withColor(Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon != null
                ? Icon(icon, color: Colors.grey.shade600)
                : null,
            suffixIcon: suffixIcon != null
                ? Icon(suffixIcon, color: Colors.grey.shade600)
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter $label';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextArea({
    required TextEditingController controller,
    required String label,
    required String hint,
    int maxLines = 3,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.label.withColor(Colors.black87)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildReferralTypeDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Referral Type',
          style: AppTypography.label.withColor(Colors.black87),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedReferralType,
          style: const TextStyle(color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Select Referral Type',
            hintStyle: const TextStyle(color: Colors.grey),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppColor.buttonbackgroundcolor,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            prefixIcon: const Icon(Icons.category, color: Colors.grey),
            suffixIcon: Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
            ),
          ),
          items: _referralTypes.map((type) {
            // Display with proper formatting
            final displayText = type
                .split('_')
                .map((word) => word[0].toUpperCase() + word.substring(1))
                .join(' ');
            return DropdownMenuItem<String>(
              value: type,
              child: Text(
                displayText,
                style: const TextStyle(color: Colors.black87),
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              _selectedReferralType = newValue;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select referral type';
            }
            return null;
          },
        ),
      ],
    );
  }
}
