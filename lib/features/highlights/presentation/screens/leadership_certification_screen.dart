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
    key: 'team_struggling_action',
    label: 'When a team member is struggling with their tasks, what do you do?',
    options: [
      'Offer help and ask what’s stopping them',
      'Give them a warning about performance',
      'Do the work myself to save time',
      'Ignore it and wait for them to improve',
    ],
  ),
  const CertificationQuestion(
    key: 'leader_definition',
    label: 'In your opinion, what is the best definition of a leader?',
    options: [
      'Helps others succeed',
      'Tells others what to do',
      'Has the most power in the room',
      'Works alone to achieve goals',
    ],
  ),
  const CertificationQuestion(
    key: 'junior_challenged_idea',
    label: 'If a junior team member challenges your idea, how do you respond?',
    options: [
      'Think openly and discuss',
      'Explain why your idea is better and dismiss theirs',
      'Ignore the challenge and proceed',
      'Reprimand them for speaking out of turn',
    ],
  ),
  const CertificationQuestion(
    key: 'leader_when_wrong',
    label: 'What should a leader do when they are wrong?',
    options: [
      'Takes responsibility and finds a solution',
      'Blames the team for the failure',
      'Tries to cover it up to save face',
      'Ignores the mistake and moves on',
    ],
  ),
  const CertificationQuestion(
    key: 'team_motivation',
    label: 'What is the most effective way to motivate a team?',
    options: [
      'Appreciation, trust and clear goals',
      'Fear of punishment or job loss',
      'Financial incentives only',
      'Competition among members',
    ],
  ),
  const CertificationQuestion(
    key: 'leadership_meaning',
    label: 'What does leadership mean to you?',
    options: [
      'Taking people forward together',
      'Being in charge of everyone',
      'Having a higher rank and status',
      'Getting others to do your work',
    ],
  ),
  const CertificationQuestion(
    key: 'different_background_team_first_step',
    label:
        'What is your first step when managing a team of different backgrounds?',
    options: [
      'Know them and align goals',
      'Impose your own working style',
      'Let them figure it out on their own',
      'Keep interactions minimal to avoid conflict',
    ],
  ),
  const CertificationQuestion(
    key: 'group_task_approach',
    label: 'What is your approach to guiding a group task?',
    options: [
      'Involve everyone and guide the team',
      'Do all the planning and decisions yourself',
      'Assign tasks without explaining the goal',
      'Let the team work without any guidance',
    ],
  ),
  const CertificationQuestion(
    key: 'team_conflict_action',
    label: 'What action do you take when there is conflict in the team?',
    options: [
      'Listen to both and solve calmly',
      'Pick a side immediately',
      'Avoid the conflict completely',
      'Force everyone to agree with your decision',
    ],
  ),
  const CertificationQuestion(
    key: 'leader_makes_others_feel',
    label: 'How does a leader make other team members feel?',
    options: [
      'Important and confident',
      'Intimidated and quiet',
      'Dependent on the leader',
      'Competitive with peers',
    ],
  ),
  const CertificationQuestion(
    key: 'team_big_achievement_action',
    label: 'What action do you take when the team achieves a big goal?',
    options: [
      'Celebrate with them',
      'Take all the credit',
      'Immediately assign the next task',
      'Downplay the achievement',
    ],
  ),
  const CertificationQuestion(
    key: 'guide_new_entrepreneurs',
    label: 'How do you guide new entrepreneurs who ask for advice?',
    options: [
      'Happily share your journey and tips',
      'Keep your business secrets to yourself',
      'Charge them high fees for advice',
      'Tell them it\'s too difficult and discourage them',
    ],
  ),
  const CertificationQuestion(
    key: 'local_business_group_thought',
    label: 'What are your thoughts on joining local business groups?',
    options: [
      'Interesting – I like helping and learning',
      'A waste of time',
      'Only useful if I get immediate sales',
      'Too competitive to be beneficial',
    ],
  ),
  const CertificationQuestion(
    key: 'silent_team_meeting_action',
    label: 'What action do you take when a team meeting goes silent?',
    options: [
      'Ask open questions to involve them',
      'End the meeting early',
      'Do all the talking yourself',
      'Point out individuals and pressure them to speak',
    ],
  ),
  const CertificationQuestion(
    key: 'leadership_starts_with',
    label: 'Leadership starts with which of the following?',
    options: [
      'Self-awareness and action',
      'A promotion and a title',
      'Having authority over others',
      'Following rules blindly',
    ],
  ),
  const CertificationQuestion(
    key: 'business_community_approach',
    label: 'What is your approach to a business community?',
    options: [
      'Learn, contribute, and connect with others',
      'Focus only on selling my products',
      'Observe without participating',
      'Compete with other businesses',
    ],
  ),
  const CertificationQuestion(
    key: 'low_confidence_person_action',
    label: 'How do you help a team member who has low confidence?',
    options: [
      'Encourage and support them',
      'Assign them easy tasks only',
      'Point out their mistakes in public',
      'Ignore them and focus on high-performers',
    ],
  ),
  const CertificationQuestion(
    key: 'support_most_in_team',
    label: 'Who should a leader support the most in the team?',
    options: [
      'Anyone trying to grow',
      'Only the top performers',
      'Only those who agree with you',
      'No one, everyone should support themselves',
    ],
  ),
  const CertificationQuestion(
    key: 'good_leadership_means',
    label: 'What does good leadership mean in practice?',
    options: [
      'Building trust and results together',
      'Achieving results at any cost',
      'Having a friendly relationship with everyone',
      'Avoiding all difficult decisions',
    ],
  ),
  const CertificationQuestion(
    key: 'feedback_frequency',
    label: 'How frequently should you give feedback to your team?',
    options: [
      'Regularly',
      'Only during annual reviews',
      'Only when someone makes a mistake',
      'Never, feedback is not necessary',
    ],
  ),
  const CertificationQuestion(
    key: 'unhappy_customer_action',
    label: 'What is your action when a customer is unhappy?',
    options: [
      'Listen fully and fix the issue',
      'Argue and defend your business',
      'Refund them immediately without listening',
      'Ignore their complaints',
    ],
  ),
  const CertificationQuestion(
    key: 'new_network_person_action',
    label: 'What action do you take when meeting a new person in your network?',
    options: [
      'Welcome and ask what they do',
      'Pitch your product immediately',
      'Wait for them to approach you first',
      'Ignore them unless they look important',
    ],
  ),
  const CertificationQuestion(
    key: 'local_event_speaking_action',
    label: 'What is your action when invited to speak at a local event?',
    options: [
      'Accept and prepare to share something useful',
      'Decline because of stage fright',
      'Accept only if you get paid a high fee',
      'Decline because it doesn\'t benefit your business',
    ],
  ),
  const CertificationQuestion(
    key: 'leadership_role_offer_action',
    label: 'What is your action when offered a new leadership role?',
    options: [
      'Ask for clarity and say yes if it fits your goals',
      'Say yes immediately without knowing details',
      'Decline because of increased responsibility',
      'Accept only for the status/title',
    ],
  ),
  const CertificationQuestion(
    key: 'great_leader_opinion',
    label: 'What is your opinion of what makes a great leader?',
    options: [
      'Focused, kind, and action-oriented',
      'Demanding, strict, and result-oriented',
      'Charismatic, famous, and powerful',
      'Quiet, observant, and hands-off',
    ],
  ),
];

class LeadershipCertificationScreen extends StatefulWidget {
  const LeadershipCertificationScreen({super.key});

  @override
  State<LeadershipCertificationScreen> createState() =>
      _LeadershipCertificationScreenState();
}

class _LeadershipCertificationScreenState
    extends State<LeadershipCertificationScreen> {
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
      final response = await apiService.get('/leadership-certification', requiresAuth: true);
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
      debugPrint('Error fetching leadership certification status: $e');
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
        '/leadership-certification',
        body: body,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          AppSnackBar.showSuccess(
            context,
            'Leadership Certification Request submitted successfully!',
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
        appBar: SharedAppBar(title: const Text('Leadership Certification')),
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
            title: const Text('Leadership Certification'),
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
      appBar: SharedAppBar(title: const Text('Leadership Certification')),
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
