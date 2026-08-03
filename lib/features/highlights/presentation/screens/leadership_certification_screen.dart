import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/widgets/form_discard_barrier.dart';
import 'package:unity/features/highlights/presentation/screens/leadership_certification_history_screen.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';

class LeadershipCertificationScreen extends StatefulWidget {
  final ProfileEntity? profile;
  const LeadershipCertificationScreen({super.key, this.profile});

  @override
  State<LeadershipCertificationScreen> createState() =>
      _LeadershipCertificationScreenState();
}

class _LeadershipCertificationScreenState
    extends State<LeadershipCertificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  // Text controllers
  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();

  // Radio / dropdown answers (keyed by API field name)
  final Map<String, String?> _answers = {
    'team_struggling_action': null,
    'leader_definition': null,
    'junior_challenged_idea': null,
    'leader_when_wrong': null,
    'team_motivation': null,
    'leadership_meaning': null,
    'different_background_team_first_step': null,
    'group_task_approach': null,
    'team_conflict_action': null,
    'leader_makes_others_feel': null,
    'team_big_achievement_action': null,
    'guide_new_entrepreneurs': null,
    'local_business_group_thought': null,
    'silent_team_meeting_action': null,
    'leadership_starts_with': null,
    'business_community_approach': null,
    'low_confidence_person_action': null,
    'support_most_in_team': null,
    'good_leadership_means': null,
    'feedback_frequency': null,
    'unhappy_customer_action': null,
    'new_network_person_action': null,
    'local_event_speaking_action': null,
    'leadership_role_offer_action': null,
    'great_leader_opinion': null,
  };

  bool _isLoading = false;
  String? _errorMessage;

  // Question definitions: field -> {question, options[]}
  static const List<Map<String, dynamic>> _questions = [
    {
      'field': 'team_struggling_action',
      'question': 'What do you do when a team member is struggling?',
      'options': [
        'Offer help and ask what\'s stopping them',
        'Tell them to figure it out',
        'Ignore and wait for results',
        'Replace them with someone else',
      ],
    },
    {
      'field': 'leader_definition',
      'question': 'How would you define a true leader?',
      'options': [
        'Helps others succeed',
        'Someone who gives orders',
        'A person with the highest title',
        'One who works alone and delivers',
      ],
    },
    {
      'field': 'junior_challenged_idea',
      'question': 'A junior challenges your idea in a meeting. What do you do?',
      'options': [
        'Think openly and discuss',
        'Dismiss it politely',
        'Get defensive',
        'Ignore and move on',
      ],
    },
    {
      'field': 'leader_when_wrong',
      'question': 'What does a leader do when they are wrong?',
      'options': [
        'Takes responsibility and finds a solution',
        'Blames the team',
        'Stays silent',
        'Justifies their decision',
      ],
    },
    {
      'field': 'team_motivation',
      'question': 'How do you keep your team motivated?',
      'options': [
        'Appreciation, trust and clear goals',
        'Strict deadlines',
        'Bonuses only',
        'By monitoring them closely',
      ],
    },
    {
      'field': 'leadership_meaning',
      'question': 'What does leadership mean to you?',
      'options': [
        'Taking people forward together',
        'Being in charge',
        'Making all decisions alone',
        'Getting the best results at any cost',
      ],
    },
    {
      'field': 'different_background_team_first_step',
      'question':
          'You are leading a team from very different backgrounds. What is your first step?',
      'options': [
        'Know them and align goals',
        'Divide tasks immediately',
        'Let them figure out roles',
        'Focus only on performance metrics',
      ],
    },
    {
      'field': 'group_task_approach',
      'question': 'How do you approach a group task?',
      'options': [
        'Involve everyone and guide the team',
        'Do most of it yourself',
        'Delegate and disengage',
        'Focus only on the final output',
      ],
    },
    {
      'field': 'team_conflict_action',
      'question': 'Two team members are in conflict. What do you do?',
      'options': [
        'Listen to both and solve calmly',
        'Take one side',
        'Ignore it and hope it resolves',
        'Separate them and move on',
      ],
    },
    {
      'field': 'leader_makes_others_feel',
      'question': 'A good leader makes others feel…',
      'options': [
        'Important and confident',
        'Dependent on the leader',
        'Replaceable',
        'Pressured to perform',
      ],
    },
    {
      'field': 'team_big_achievement_action',
      'question': 'When your team achieves something big, you…',
      'options': [
        'Celebrate with them',
        'Move on to the next task',
        'Take credit individually',
        'Critique what could have been better',
      ],
    },
    {
      'field': 'guide_new_entrepreneurs',
      'question':
          'A new entrepreneur asks you to guide them. What do you do?',
      'options': [
        'Happily share your journey and tips',
        'Redirect them to Google',
        'Share only if they pay',
        'Avoid, as it distracts you',
      ],
    },
    {
      'field': 'local_business_group_thought',
      'question':
          'Someone invites you to join a local business group. Your thought?',
      'options': [
        'Interesting – I like helping and learning',
        'Only if it benefits me directly',
        'Too busy for this',
        'Not interested in groups',
      ],
    },
    {
      'field': 'silent_team_meeting_action',
      'question': 'In a team meeting, some people are silent. What do you do?',
      'options': [
        'Ask open questions to involve them',
        'Let them be quiet',
        'Speak for them',
        'End the meeting early',
      ],
    },
    {
      'field': 'leadership_starts_with',
      'question': 'You believe leadership starts with…',
      'options': [
        'Self-awareness and action',
        'Authority and power',
        'A big title',
        'Managing others',
      ],
    },
    {
      'field': 'business_community_approach',
      'question': 'How do you approach your business community?',
      'options': [
        'Learn, contribute, and connect with others',
        'Attend only when required',
        'Compete silently',
        'Observe from a distance',
      ],
    },
    {
      'field': 'low_confidence_person_action',
      'question': 'You meet someone with low confidence. What do you do?',
      'options': [
        'Encourage and support them',
        'Ignore as it\'s not your job',
        'Tell them to toughen up',
        'Move on to confident people',
      ],
    },
    {
      'field': 'support_most_in_team',
      'question': 'Who do you support the most in your team?',
      'options': [
        'Anyone trying to grow',
        'Only top performers',
        'Those who agree with you',
        'No one – they are on their own',
      ],
    },
    {
      'field': 'good_leadership_means',
      'question': 'Good leadership to you means…',
      'options': [
        'Building trust and results together',
        'Hitting targets no matter what',
        'Being liked by everyone',
        'Staying out of conflicts',
      ],
    },
    {
      'field': 'feedback_frequency',
      'question': 'How often do you give feedback to your team?',
      'options': [
        'Regularly',
        'Only when something goes wrong',
        'Rarely',
        'Never – they should know themselves',
      ],
    },
    {
      'field': 'unhappy_customer_action',
      'question': 'An unhappy customer complains. What do you do?',
      'options': [
        'Listen fully and fix the issue',
        'Defend your team\'s decision',
        'Escalate to someone else',
        'Offer a discount and move on',
      ],
    },
    {
      'field': 'new_network_person_action',
      'question': 'A new person joins your network. What do you do?',
      'options': [
        'Welcome and ask what they do',
        'Wait for them to approach you',
        'Share your profile and leave',
        'Ignore unless they are relevant',
      ],
    },
    {
      'field': 'local_event_speaking_action',
      'question':
          'You are asked to speak at a local event. What do you do?',
      'options': [
        'Accept and prepare to share something useful',
        'Decline – you\'re not ready',
        'Accept only for the exposure',
        'Ask for payment first',
      ],
    },
    {
      'field': 'leadership_role_offer_action',
      'question':
          'You are offered a leadership role you didn\'t expect. What do you do?',
      'options': [
        'Ask for clarity and say yes if it fits your goals',
        'Refuse – you don\'t want responsibility',
        'Say yes without thinking',
        'Ask if it comes with more pay',
      ],
    },
    {
      'field': 'great_leader_opinion',
      'question': 'In your opinion, a great leader is…',
      'options': [
        'Focused, kind, and action-oriented',
        'Firm and authoritative',
        'Popular and social',
        'Someone who never makes mistakes',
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
        _errorMessage = 'Please answer all questions before submitting.';
      });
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
        '/leadership-certification',
        body: body,
        requiresAuth: true,
      );

      if (!mounted) return;

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          data['status'] == true) {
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
    final level = result?['certification_level'] ?? '—';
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
            _resultRow('Level', level),
            const SizedBox(height: 8),
            _resultRow('Score', '$score / 100'),
            const SizedBox(height: 8),
            _resultRow('Percentage', '$pct%'),
            const SizedBox(height: 16),
            Text(
              'Your leadership certification has been submitted successfully.',
              style: AppTypography.caption.withColor(AppColor.textSecondary),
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
          title: const Text('Leadership Certificate'),
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: 'Submission History',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const LeadershipCertificationHistoryScreen(),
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
          Icon(Icons.verified_rounded, color: AppColor.primary, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leadership Certification',
                  style: AppTypography.body.semiBold
                      .withColor(AppColor.textHeading),
                ),
                const SizedBox(height: 4),
                Text(
                  'Answer 25 questions honestly. We will assess your leadership mindset and award the right certification level.',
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
    final sections = <Widget>[];
    const sectionTitles = [
      'Leadership Mindset',
      'Team & Communication',
      'Conflict & Culture',
      'Community & Growth',
      'Vision & Values',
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
                  color: selected ? AppColor.primary : AppColor.textTertiary,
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
      hintStyle: AppTypography.body.withColor(AppColor.inputPlaceholder),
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
