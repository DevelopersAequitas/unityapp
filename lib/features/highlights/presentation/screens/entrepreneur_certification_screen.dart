import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class CertificationQuestion {
  final String key;
  final String label;
  final List<String> options;

  const CertificationQuestion({
    required this.key,
    required this.label,
    required this.options,
  });
}

final List<CertificationQuestion> _questions = [
  const CertificationQuestion(
    key: 'business_start_reason',
    label: 'What is your main reason for starting a business?',
    options: [
      'To follow my passion and build something of my own',
      'To make quick money without much effort',
      'Because I couldn\'t find a job',
      'To work fewer hours than a regular job',
    ],
  ),
  const CertificationQuestion(
    key: 'business_failure_reaction',
    label: 'How do you react when your business faces a failure?',
    options: [
      'Pause, analyze, and find what I can improve',
      'Get frustrated and blame external factors',
      'Immediately quit and start something else',
      'Ignore it and hope it resolves itself',
    ],
  ),
  const CertificationQuestion(
    key: 'successful_entrepreneur_definition',
    label: 'What is your definition of a successful entrepreneur?',
    options: [
      'Someone who learns and grows from every failure',
      'Someone who makes the most profit',
      'Someone who works completely alone',
      'Someone who achieves fame and media attention',
    ],
  ),
  const CertificationQuestion(
    key: 'business_purpose_frequency',
    label: 'How often do you reflect on your business purpose?',
    options: [
      'Regularly – I know why I am doing this',
      'Only when things are going bad',
      'Rarely or never',
      'Only during annual planning',
    ],
  ),
  const CertificationQuestion(
    key: 'business_challenge_approach',
    label: 'How do you approach a major business challenge?',
    options: [
      'Break it into smaller steps and solve',
      'Avoid it and focus on easier tasks',
      'Wait for someone else to resolve it',
      'Make quick decisions without a plan',
    ],
  ),
  const CertificationQuestion(
    key: 'finance_tracking_frequency',
    label: 'How frequently do you track your business finances?',
    options: [
      'Weekly or more often',
      'Monthly',
      'Quarterly',
      'Only during tax season',
    ],
  ),
  const CertificationQuestion(
    key: 'pricing_decision_method',
    label: 'How do you decide the pricing for your products/services?',
    options: [
      'Based on costs + value to customers',
      'Slightly cheaper than the cheapest competitor',
      'Guessing based on what feels right',
      'Charging whatever the customer asks',
    ],
  ),
  const CertificationQuestion(
    key: 'business_systems_status',
    label: 'Do you follow clear systems for billing, tracking, and operations?',
    options: [
      'Yes, I follow clear systems (billing, tracking, etc.)',
      'No, I handle everything manually as it comes',
      'Partially, but they are not documented',
      'I do not think systems are necessary',
    ],
  ),
  const CertificationQuestion(
    key: 'unhappy_customer_response',
    label: 'How do you respond to an unhappy customer?',
    options: [
      'Say sorry and promise to fix it',
      'Argue and defend my product/service',
      'Ignore their messages or calls',
      'Refund them immediately and block them',
    ],
  ),
  const CertificationQuestion(
    key: 'money_separation_status',
    label: 'Do you separate your personal finances from your business finances?',
    options: [
      'Yes, always',
      'No, I use the same bank account',
      'Sometimes, depending on cash flow',
      'I do not see the need to separate them',
    ],
  ),
  const CertificationQuestion(
    key: 'failure_recovery_action',
    label: 'What is your immediate action to recover from a business failure?',
    options: [
      'Review what went wrong and improve it',
      'Cover up the failure to save face',
      'Complain to peers and network',
      'Take a long break and avoid business decisions',
    ],
  ),
  const CertificationQuestion(
    key: 'major_decision_method',
    label: 'What method do you use to make major business decisions?',
    options: [
      'Analyze data, feedback, and expert opinions',
      'Follow my gut feeling only',
      'Do what competitors are doing',
      'Ask family and friends with no business experience',
    ],
  ),
  const CertificationQuestion(
    key: 'competitor_growth_response',
    label: 'How do you respond when a competitor shows rapid growth?',
    options: [
      'Learn from them and innovate better',
      'Try to copy their exact strategy',
      'Complain about their pricing or tactics',
      'Ignore them completely',
    ],
  ),
  const CertificationQuestion(
    key: 'new_idea_action',
    label: 'What action do you take when you have a new business idea?',
    options: [
      'I try a small pilot or test it quickly',
      'Invest all my capital immediately',
      'Write a 50-page business plan before testing',
      'Forget about it after a few days',
    ],
  ),
  const CertificationQuestion(
    key: 'risk_approach',
    label: 'What is your approach to taking business risks?',
    options: [
      'Take small calculated risks',
      'Avoid any risk completely',
      'Take huge high-stakes risks without research',
      'Let others take the risk first',
    ],
  ),
  const CertificationQuestion(
    key: 'networking_belief',
    label: 'What is your belief regarding business networking?',
    options: [
      'I believe in connecting and learning from others',
      'It is a waste of time compared to doing work',
      'It is only useful for selling directly',
      'Too competitive to be honest',
    ],
  ),
  const CertificationQuestion(
    key: 'conflict_handling',
    label: 'How do you handle internal or partner conflicts?',
    options: [
      'Discuss openly and resolve quickly',
      'Avoid the conversation and wait it out',
      'Impose my decision without discussion',
      'Involve external legal options immediately',
    ],
  ),
  const CertificationQuestion(
    key: 'team_motivation_method',
    label: 'How do you motivate your team or collaborators?',
    options: [
      'Through appreciation and sharing success stories',
      'By threatening them with replacement',
      'With financial bonuses only',
      'By setting impossible targets',
    ],
  ),
  const CertificationQuestion(
    key: 'business_meet_frequency',
    label: 'How frequently do you attend business meets or industry events?',
    options: [
      'Regularly, I attend business meets',
      'Only when invited to speak',
      'Very rarely or never',
      'Only when my sales are low',
    ],
  ),
  const CertificationQuestion(
    key: 'community_growth_belief',
    label: 'Do you believe that collaboration with a community leads to growth?',
    options: [
      'Yes, I believe collaboration leads to growth',
      'No, I believe in pure competition only',
      'Only if I benefit more than others',
      'Community participation is just for branding',
    ],
  ),
  const CertificationQuestion(
    key: 'five_year_business_vision',
    label: 'What is your five-year business vision?',
    options: [
      'Growing with clear goals',
      'Exit and sell the business',
      'Keep the status quo exactly as is',
      'Haven\'t thought about it yet',
    ],
  ),
  const CertificationQuestion(
    key: 'success_meaning',
    label: 'What does success mean to you?',
    options: [
      'Recognition, stability, and impact',
      'Having the highest bank balance',
      'Working 100 hours a week',
      'Defeating all competitors',
    ],
  ),
  const CertificationQuestion(
    key: 'work_life_balance_method',
    label: 'How do you manage work-life balance?',
    options: [
      'I plan time for family and self-care',
      'Work comes first, everything else is secondary',
      'I let work take over all my free time',
      'I balance it by working less',
    ],
  ),
  const CertificationQuestion(
    key: 'society_value_belief',
    label: 'Do you believe your business creates real value for society?',
    options: [
      'Yes, I solve real problems for people',
      'No, it is only a transaction for profit',
      'Partially, but not a priority',
      'Value is subjective, I only care about sales',
    ],
  ),
  const CertificationQuestion(
    key: 'future_mentorship_belief',
    label: 'What is your belief on future mentorship?',
    options: [
      'Yes, I believe in giving back',
      'No, others should learn the hard way like I did',
      'I will mentor only if I get paid high fees',
      'I don\'t have enough knowledge to mentor',
    ],
  ),
];

class EntrepreneurCertificationScreen extends StatefulWidget {
  const EntrepreneurCertificationScreen({super.key});

  @override
  State<EntrepreneurCertificationScreen> createState() =>
      _EntrepreneurCertificationScreenState();
}

class _EntrepreneurCertificationScreenState
    extends State<EntrepreneurCertificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactNoController = TextEditingController();

  final Map<String, String> _answers = {};
  int _currentStep = 0; // Step 0 (Contacts), Steps 1-5 (Questions)
  bool _isLoading = false;
  bool _isInitLoading = true;
  Map<String, dynamic>? _submissionData;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
  }

  Future<void> _fetchStatus() async {
    setState(() => _isInitLoading = true);
    try {
      final apiService = ApiService();
      final response = await apiService.get('/entrepreneur-certification', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final body = jsonDecode(response.body);
        if (body['status'] == true && body['data'] != null) {
          final sub = _parseSubmission(body['data']);
          if (sub != null) {
            setState(() {
              _submissionData = sub;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching entrepreneur certification status: $e');
    } finally {
      setState(() => _isInitLoading = false);
    }
  }

  Map<String, dynamic>? _parseSubmission(dynamic data) {
    if (data == null) return null;
    if (data is List) {
      if (data.isNotEmpty && data.first is Map) {
        return Map<String, dynamic>.from(data.first as Map);
      }
      return null;
    }
    if (data is Map) {
      if (data.containsKey('id') || data.containsKey('total_score')) {
        return Map<String, dynamic>.from(data);
      }
      for (final val in data.values) {
        if (val is List && val.isNotEmpty && val.first is Map) {
          return Map<String, dynamic>.from(val.first as Map);
        }
      }
    }
    return null;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _contactNoController.dispose();
    super.dispose();
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year} • ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildHistoryViewContent() {
    final data = _submissionData!;
    final name = data['full_name'] ?? '';
    final business = data['business_name'] ?? '';
    final email = data['email'] ?? '';
    final contact = data['contact_no'] ?? '';
    final rawStatus = data['status']?.toString() ?? 'new';
    final status = rawStatus == 'new' ? 'Nominated' : rawStatus;
    final submittedAt = data['created_at'] ?? data['updated_at'] ?? '';
    final tier = data['certification_tier']?.toString() ?? '';
    final score = data['total_score']?.toString() ?? '';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Certification Request',
                      style: AppTypography.titleSmall.bold.copyWith(color: AppColor.textPrimary),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColor.primary.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        status,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildDetailRow('Full Name', name),
                _buildDetailDivider(),
                _buildDetailRow('Business Name', business),
                _buildDetailDivider(),
                _buildDetailRow('Email', email),
                _buildDetailDivider(),
                _buildDetailRow('Contact Number', contact),
                if (tier.isNotEmpty) ...[
                  _buildDetailDivider(),
                  _buildDetailRow('Certification Tier', tier),
                ],
                if (score.isNotEmpty) ...[
                  _buildDetailDivider(),
                  _buildDetailRow('Total Score', score),
                ],
                _buildDetailDivider(),
                _buildDetailRow('Submitted On', _formatDate(submittedAt)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.bodySmall.bold.copyWith(color: AppColor.textPrimary),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(color: Colors.grey.shade100, height: 1),
    );
  }

  bool _validateCurrentStep() {
    if (_currentStep == 0) {
      return _formKey.currentState!.validate();
    } else {
      final startIdx = (_currentStep - 1) * 5;
      final endIdx = startIdx + 5;
      for (int i = startIdx; i < endIdx; i++) {
        final q = _questions[i];
        if (_answers[q.key] == null) {
          AppSnackBar.showError(
            context,
            'Please answer all questions before proceeding.',
          );
          return false;
        }
      }
      return true;
    }
  }

  Future<void> _submit() async {
    if (_submissionData != null) {
      AppSnackBar.showError(context, 'You have already submitted the form.');
      return;
    }
    setState(() => _isLoading = true);

    try {
      final apiService = ApiService();
      final body = {
        'full_name': _fullNameController.text.trim(),
        'business_name': _businessNameController.text.trim(),
        'email': _emailController.text.trim(),
        'contact_no': _contactNoController.text.trim(),
        ..._answers,
      };

      final response = await apiService.post(
        '/entrepreneur-certification',
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          AppSnackBar.showSuccess(
            context,
            'Entrepreneur Certification Request submitted successfully!',
          );
          Navigator.pop(context);
        }
      } else {
        if (mounted) {
          final errorMsg = apiService.extractErrorMessage(response);
          AppSnackBar.showError(context, errorMsg);
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(
          context,
          e.toString().replaceAll('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildFormContent() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_buildProgressIndicator(), _buildStepContent()],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.shade200,
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(child: _buildNavigationButtons()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitLoading) {
      return Scaffold(
        backgroundColor: Colors.grey.shade100,
        appBar: SharedAppBar(title: const Text('Entrepreneur Certification')),
        body: const Center(
          child: CircularProgressIndicator(
            color: AppColor.primary,
          ),
        ),
      );
    }

    if (_submissionData != null) {
      return DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: Colors.grey.shade100,
          appBar: SharedAppBar(
            title: const Text('Entrepreneur Certification'),
            bottom: TabBar(
              tabs: const [
                Tab(text: 'Request Form'),
                Tab(text: 'Past History'),
              ],
              labelStyle: AppTypography.titleSmall.bold,
              unselectedLabelStyle: AppTypography.titleSmall,
              labelColor: AppColor.primary,
              unselectedLabelColor: AppColor.textSecondary,
              indicatorColor: AppColor.primary,
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
            ),
          ),
          body: TabBarView(
            children: [
              _buildFormContent(),
              _buildHistoryViewContent(),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: SharedAppBar(title: const Text('Entrepreneur Certification')),
      body: _buildFormContent(),
    );
  }

  Widget _buildProgressIndicator() {
    final progress = _currentStep / 5.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _currentStep == 0
                  ? 'Contact Details'
                  : 'Section $_currentStep of 5',
              style: AppTypography.labelMedium.withColor(
                AppColor.textSecondary,
              ),
            ),
            Text(
              '${(_currentStep * 100 ~/ 5)}%',
              style: AppTypography.labelMedium.withColor(AppColor.primary).bold,
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.grey.shade200,
          valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
          borderRadius: BorderRadius.circular(4),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildStepContent() {
    if (_currentStep == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Full Name *'),
          TextFormField(
            controller: _fullNameController,
            decoration: _buildInputDecoration('Enter full name'),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Full name is required'
                : null,
          ),
          const SizedBox(height: 20),
          _buildFieldLabel('Business Name *'),
          TextFormField(
            controller: _businessNameController,
            decoration: _buildInputDecoration('Enter business name'),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Business name is required'
                : null,
          ),
          const SizedBox(height: 20),
          _buildFieldLabel('Email *'),
          TextFormField(
            controller: _emailController,
            decoration: _buildInputDecoration('Enter email address'),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return 'Email is required';
              if (!RegExp(
                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(val.trim())) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: 20),
          _buildFieldLabel('Contact Number *'),
          TextFormField(
            controller: _contactNoController,
            keyboardType: TextInputType.phone,
            decoration: _buildInputDecoration('Enter contact number'),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Contact number is required'
                : null,
          ),
        ],
      );
    } else {
      final startIdx = (_currentStep - 1) * 5;
      final endIdx = startIdx + 5;
      final stepQuestions = _questions.sublist(startIdx, endIdx);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: stepQuestions.asMap().entries.map((entry) {
          final localIdx = entry.key;
          final question = entry.value;
          final globalIdx = startIdx + localIdx;
          return _buildQuestionWidget(question, globalIdx);
        }).toList(),
      );
    }
  }

  Widget _buildQuestionWidget(CertificationQuestion question, int index) {
    final selectedOption = _answers[question.key];
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Q${index + 1}. ${question.label}',
            style: AppTypography.titleSmall.bold.withColor(
              AppColor.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          ...question.options.map((opt) {
            final isSelected = selectedOption == opt;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: _buildOptionCard(
                option: opt,
                isSelected: isSelected,
                onTap: () {
                  setState(() {
                    _answers[question.key] = opt;
                  });
                },
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required String option,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColor.primaryUltraLight : Colors.white,
          border: Border.all(
            color: isSelected ? AppColor.primary : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColor.primary : Colors.white,
                border: Border.all(
                  color: isSelected ? AppColor.primary : Colors.grey.shade400,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                option,
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColor.primary : AppColor.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Row(
      children: [
        if (_currentStep > 0) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: _isLoading
                  ? null
                  : () {
                      setState(() {
                        _currentStep--;
                      });
                    },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text('Back', style: AppTypography.buttonOutline),
            ),
          ),
          const SizedBox(width: 16),
        ],
        Expanded(
          child: PrimaryPillButton(
            onPressed: _isLoading
                ? null
                : () {
                    if (_validateCurrentStep()) {
                      if (_currentStep < 5) {
                        setState(() {
                          _currentStep++;
                        });
                      } else {
                        _submit();
                      }
                    }
                  },
            label: _currentStep == 5 ? 'Submit' : 'Next',
            isLoading: _isLoading,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTypography.labelMedium),
    );
  }

  InputDecoration _buildInputDecoration(String hintText) {
    final borderStyle = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: Colors.grey.shade300),
    );
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: Colors.white,
      border: borderStyle,
      enabledBorder: borderStyle,
      focusedBorder: borderStyle.copyWith(
        borderSide: const BorderSide(color: AppColor.primary, width: 2),
      ),
    );
  }
}
