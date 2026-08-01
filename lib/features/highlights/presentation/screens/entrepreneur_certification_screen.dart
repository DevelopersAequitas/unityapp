import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/features/highlights/presentation/screens/entrepreneur_certification_history_screen.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

class EntrepreneurCertificationScreen extends StatefulWidget {
  final ProfileEntity? profile;
  const EntrepreneurCertificationScreen({super.key, this.profile});

  @override
  State<EntrepreneurCertificationScreen> createState() =>
      _EntrepreneurCertificationScreenState();
}

class _EntrepreneurCertificationScreenState
    extends State<EntrepreneurCertificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // Text controllers
  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();

  // Radio / dropdown answers (keyed by API field name)
  final Map<String, String?> _answers = {
    'business_start_reason': null,
    'business_failure_reaction': null,
    'successful_entrepreneur_definition': null,
    'business_purpose_frequency': null,
    'business_challenge_approach': null,
    'finance_tracking_frequency': null,
    'pricing_decision_method': null,
    'business_systems_status': null,
    'unhappy_customer_response': null,
    'money_separation_status': null,
    'failure_recovery_action': null,
    'major_decision_method': null,
    'competitor_growth_response': null,
    'new_idea_action': null,
    'risk_approach': null,
    'networking_belief': null,
    'conflict_handling': null,
    'team_motivation_method': null,
    'business_meet_frequency': null,
    'community_growth_belief': null,
    'five_year_business_vision': null,
    'success_meaning': null,
    'work_life_balance_method': null,
    'society_value_belief': null,
    'future_mentorship_belief': null,
  };

  bool _isLoading = false;
  String? _errorMessage;

  // Question definitions: field -> {question, options[]}
  static const List<Map<String, dynamic>> _questions = [
    {
      'field': 'business_start_reason',
      'question': 'Why did you start your business?',
      'options': [
        'To follow my passion and build something of my own',
        'To earn more money than a job',
        'Because I had no other option',
        'To solve a problem I faced personally',
      ],
    },
    {
      'field': 'business_failure_reaction',
      'question': 'When something fails in your business, what do you do?',
      'options': [
        'Pause, analyze, and find what I can improve',
        'Blame the market or others',
        'Quit and start something new',
        'Keep doing the same thing and hope it works',
      ],
    },
    {
      'field': 'successful_entrepreneur_definition',
      'question': 'How would you define a successful entrepreneur?',
      'options': [
        'Someone who learns and grows from every failure',
        'Someone who makes a lot of money',
        'Someone who is famous and well-known',
        'Someone who has a big team',
      ],
    },
    {
      'field': 'business_purpose_frequency',
      'question': 'How often do you think about the purpose of your business?',
      'options': [
        'Regularly – I know why I am doing this',
        'Sometimes when things get tough',
        'Rarely – I focus on survival',
        'I have not thought about it much',
      ],
    },
    {
      'field': 'business_challenge_approach',
      'question': 'When you face a big business challenge, what is your approach?',
      'options': [
        'Break it into smaller steps and solve',
        'Wait and see if it resolves itself',
        'Ask someone to handle it for me',
        'Ignore it and focus on other things',
      ],
    },
    {
      'field': 'finance_tracking_frequency',
      'question': 'How often do you track your business finances?',
      'options': [
        'Weekly or more often',
        'Monthly',
        'Only when needed',
        'I don\'t really track them',
      ],
    },
    {
      'field': 'pricing_decision_method',
      'question': 'How do you decide the pricing for your product or service?',
      'options': [
        'Based on costs + value to customers',
        'I copy what competitors charge',
        'I guess what feels right',
        'I charge whatever clients want to pay',
      ],
    },
    {
      'field': 'business_systems_status',
      'question': 'Do you have clear systems in your business?',
      'options': [
        'Yes, I follow clear systems (billing, tracking, etc.)',
        'I am building them slowly',
        'I manage everything informally',
        'No, I handle things case by case',
      ],
    },
    {
      'field': 'unhappy_customer_response',
      'question': 'What do you do when a customer is unhappy?',
      'options': [
        'Say sorry and promise to fix it',
        'Listen, understand, and resolve quickly',
        'Try to explain why it was not my fault',
        'Avoid the situation',
      ],
    },
    {
      'field': 'money_separation_status',
      'question': 'Do you keep personal and business money separate?',
      'options': [
        'Yes, always',
        'Most of the time',
        'Sometimes I mix them',
        'No, I use one account for both',
      ],
    },
    {
      'field': 'failure_recovery_action',
      'question': 'When you face a setback or failure, what do you do?',
      'options': [
        'Review what went wrong and improve it',
        'Take a break and come back later',
        'Feel upset and struggle to move on',
        'Give up on that idea',
      ],
    },
    {
      'field': 'major_decision_method',
      'question': 'How do you make major business decisions?',
      'options': [
        'Analyze data, feedback, and expert opinions',
        'Go with my gut feeling',
        'Ask my family or friends',
        'Wait and let things unfold on their own',
      ],
    },
    {
      'field': 'competitor_growth_response',
      'question': 'When a competitor grows faster than you, what do you do?',
      'options': [
        'Learn from them and innovate better',
        'Copy their strategies',
        'Feel frustrated and lose motivation',
        'Ignore them and stay on my path',
      ],
    },
    {
      'field': 'new_idea_action',
      'question': 'When you get a new idea, what do you do?',
      'options': [
        'I try a small pilot or test it quickly',
        'I plan it thoroughly before starting',
        'I wait to see if others do it first',
        'I get excited but rarely act on it',
      ],
    },
    {
      'field': 'risk_approach',
      'question': 'How do you approach risk in business?',
      'options': [
        'Take small calculated risks',
        'Avoid risk as much as possible',
        'Take big bold risks',
        'I haven\'t thought much about risk',
      ],
    },
    {
      'field': 'networking_belief',
      'question': 'What is your belief about networking?',
      'options': [
        'I believe in connecting and learning from others',
        'I network only when I need something',
        'I prefer to work alone',
        'Networking is overrated',
      ],
    },
    {
      'field': 'conflict_handling',
      'question': 'How do you handle conflict in a business relationship?',
      'options': [
        'Discuss openly and resolve quickly',
        'Avoid the conflict to keep peace',
        'Let the other person win',
        'Cut ties immediately',
      ],
    },
    {
      'field': 'team_motivation_method',
      'question': 'How do you motivate your team or collaborators?',
      'options': [
        'Through appreciation and sharing success stories',
        'By setting tough targets',
        'By paying more when possible',
        'I mostly work alone',
      ],
    },
    {
      'field': 'business_meet_frequency',
      'question': 'How often do you attend business meetings or events?',
      'options': [
        'Regularly, I attend business meets',
        'Occasionally when relevant',
        'Rarely, only when forced',
        'I avoid such events',
      ],
    },
    {
      'field': 'community_growth_belief',
      'question': 'Do you believe in growing together as a community?',
      'options': [
        'Yes, I believe collaboration leads to growth',
        'Sometimes, depends on the situation',
        'I prefer competing individually',
        'No, business is a solo journey',
      ],
    },
    {
      'field': 'five_year_business_vision',
      'question': 'What is your 5-year vision for your business?',
      'options': [
        'Growing with clear goals',
        'Just surviving and sustaining',
        'Selling the business',
        'I haven\'t planned that far ahead',
      ],
    },
    {
      'field': 'success_meaning',
      'question': 'What does success mean to you?',
      'options': [
        'Recognition, stability, and impact',
        'Financial freedom',
        'Fame and popularity',
        'Just being comfortable',
      ],
    },
    {
      'field': 'work_life_balance_method',
      'question': 'How do you manage work-life balance?',
      'options': [
        'I plan time for family and self-care',
        'Business comes first, always',
        'I struggle with balance',
        'I haven\'t thought about it much',
      ],
    },
    {
      'field': 'society_value_belief',
      'question': 'Do you believe your business creates value for society?',
      'options': [
        'Yes, I solve real problems for people',
        'Somewhat, but I focus more on profit',
        'Not really, I\'m focused on survival',
        'I haven\'t thought about it',
      ],
    },
    {
      'field': 'future_mentorship_belief',
      'question': 'Are you open to mentoring others in the future?',
      'options': [
        'Yes, I believe in giving back',
        'Maybe, once I am more successful',
        'No, I prefer to focus on myself',
        'I don\'t think I\'d be good at it',
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
  }

  void _prefillFromProfile() {
    ProfileEntity? profile = widget.profile;
    if (profile == null) {
      try {
        final profileState = context.read<ProfileBloc>().state;
        if (profileState is ProfileSuccess) {
          profile = profileState.profile;
        }
      } catch (_) {}
    }

    if (profile != null) {
      _fullNameController.text = profile.fullName;
      _emailController.text = profile.email ?? '';
      _contactController.text = profile.phone ?? '';
      _businessNameController.text = profile.companyName ?? '';
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  bool _hasUnsavedChanges() {
    return _fullNameController.text.trim().isNotEmpty ||
        _businessNameController.text.trim().isNotEmpty ||
        _answers.values.any((v) => v != null);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate all radio questions are answered
    final unanswered =
        _questions.where((q) => _answers[q['field']] == null).toList();
    if (unanswered.isNotEmpty) {
      setState(() {
        _errorMessage =
            'Please answer all questions before submitting.';
      });
      // Scroll to top so user sees the error
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await AuthStorage().getToken();
      if (token == null || token.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Please sign in to submit this form.'),
              backgroundColor: AppColor.error,
            ),
          );
        }
        setState(() => _isLoading = false);
        return;
      }

      final body = <String, dynamic>{
        'full_name': _fullNameController.text.trim(),
        'business_name': _businessNameController.text.trim(),
        'email': _emailController.text.trim(),
        'contact_no': _contactController.text.trim(),
        ..._answers.map((k, v) => MapEntry(k, v ?? '')),
      };

      final response = await _apiService.post(
        '/entrepreneur-certification',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          data['status'] == true) {
        // Show result dialog
        final result = data['data'];
        _showResultDialog(result);
      } else {
        final msg =
            data['message'] ?? data['error'] ?? 'Failed to submit form.';
        setState(() => _errorMessage = msg);
      }
    } catch (e) {
      setState(() => _errorMessage = 'Error: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showResultDialog(Map<String, dynamic>? result) {
    final tier = result?['certification_tier'] ?? '—';
    final score = result?['total_score']?.toString() ?? '—';
    final pct = result?['percentage']?.toString() ?? '—';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: AppColor.background,
        title: Row(
          children: [
            Icon(Icons.verified_rounded, color: AppColor.primary, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Certification Submitted!',
                style:
                    AppTypography.body.semiBold.withColor(AppColor.textHeading),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _resultRow('Tier', tier),
            const SizedBox(height: 8),
            _resultRow('Score', '$score / 100'),
            const SizedBox(height: 8),
            _resultRow('Percentage', '$pct%'),
            const SizedBox(height: 16),
            Text(
              'Your entrepreneur certification has been submitted successfully.',
              style:
                  AppTypography.caption.withColor(AppColor.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(
              'Done',
              style: AppTypography.body.semiBold.withColor(AppColor.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Row(
      children: [
        Text(
          '$label: ',
          style:
              AppTypography.caption.semiBold.withColor(AppColor.textSecondary),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.caption.medium.withColor(AppColor.textPrimary),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormDiscardBarrier(
      hasUnsavedChanges: _hasUnsavedChanges,
      child: Scaffold(
        backgroundColor: AppColor.backgroundLight,
        appBar: SharedAppBar(
          title: const Text('Entrepreneur Certificate'),
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'Submission History',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const EntrepreneurCertificationHistoryScreen(),
                  ),
                );
              },
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Intro banner
                _infoBanner(),
                const SizedBox(height: 16),

                // Error message
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColor.error.withAlpha(26),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColor.error),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: AppTypography.body.withColor(AppColor.error),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Personal info section
                _sectionCard(
                  title: 'Personal & Business Information',
                  child: Column(
                    children: [
                      _input(
                        controller: _fullNameController,
                        label: 'Full Name *',
                        hint: 'e.g. John Doe',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your full name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _businessNameController,
                        label: 'Business Name *',
                        hint: 'e.g. Acme Innovations Ltd',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your business name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _emailController,
                        label: 'Email *',
                        hint: 'e.g. john.doe@example.com',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Enter your email';
                          }
                          final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                          if (!emailRegex.hasMatch(v.trim())) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      _input(
                        controller: _contactController,
                        label: 'Contact Number *',
                        hint: 'e.g. +919876543210',
                        keyboardType: TextInputType.phone,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your contact number'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Dynamic questionnaire sections
                ..._buildQuestionSections(),
                const SizedBox(height: 24),

                // Submit button
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor:
                          AppColor.primary.withAlpha(153),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            'Submit for Certification',
                            style: AppTypography.body.semiBold
                                .withColor(Colors.white),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColor.primary.withAlpha(26),
            AppColor.primary.withAlpha(10),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primary.withAlpha(77)),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events_rounded,
              color: AppColor.primary, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Entrepreneur Certification',
                  style: AppTypography.body.semiBold
                      .withColor(AppColor.textHeading),
                ),
                const SizedBox(height: 4),
                Text(
                  'Answer 25 questions honestly. We will assess your entrepreneurial mindset and award the right certification tier.',
                  style:
                      AppTypography.caption.withColor(AppColor.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildQuestionSections() {
    // Group questions into sections of 5
    final sections = <Widget>[];
    const sectionTitles = [
      'Mindset & Vision',
      'Operations & Finance',
      'Customer & Systems',
      'Decision Making & Risk',
      'Leadership & Community',
    ];

    for (int i = 0; i < _questions.length; i += 5) {
      final sectionIndex = i ~/ 5;
      final sectionTitle = sectionIndex < sectionTitles.length
          ? sectionTitles[sectionIndex]
          : 'Section ${sectionIndex + 1}';
      final sectionQuestions = _questions.sublist(
        i,
        (i + 5 < _questions.length) ? i + 5 : _questions.length,
      );

      sections.add(
        _sectionCard(
          title: sectionTitle,
          child: Column(
            children: sectionQuestions.asMap().entries.map((entry) {
              final qIndex = entry.key;
              final q = entry.value;
              return Column(
                children: [
                  if (qIndex > 0) const SizedBox(height: 16),
                  _radioQuestion(
                    field: q['field'] as String,
                    questionText: q['question'] as String,
                    options: List<String>.from(q['options'] as List),
                    questionNumber: i + qIndex + 1,
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      );
      if (i + 5 < _questions.length) {
        sections.add(const SizedBox(height: 16));
      }
    }
    return sections;
  }

  Widget _radioQuestion({
    required String field,
    required String questionText,
    required List<String> options,
    required int questionNumber,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            style: AppTypography.bodySmall.withColor(AppColor.textPrimary),
            children: [
              TextSpan(
                text: 'Q$questionNumber. ',
                style: AppTypography.bodySmall.semiBold
                    .withColor(AppColor.primary),
              ),
              TextSpan(text: questionText),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ...options.map((opt) => _radioOption(field: field, value: opt)),
      ],
    );
  }

  Widget _radioOption({required String field, required String value}) {
    final selected = _answers[field] == value;
    return GestureDetector(
      onTap: () => setState(() => _answers[field] = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColor.primary.withAlpha(20)
              : AppColor.inputBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColor.primary : AppColor.inputBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color:
                      selected ? AppColor.primary : AppColor.textTertiary,
                  width: 2,
                ),
                color: selected ? AppColor.primary : Colors.transparent,
              ),
              child: selected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value,
                style: AppTypography.caption.withColor(
                  selected ? AppColor.primary : AppColor.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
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
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle:
          AppTypography.body.withColor(AppColor.inputPlaceholder),
      filled: true,
      fillColor: AppColor.inputBackground,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColor.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: AppColor.inputBorderFocused, width: 1.5),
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
