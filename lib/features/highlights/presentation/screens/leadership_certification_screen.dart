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
import 'package:unity/features/highlights/presentation/widgets/certificate_viewer_dialog.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:iconsax/iconsax.dart';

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

  // PageView controller
  late final PageController _pageController;
  int _currentPage = 0;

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
      'question': 'What do you do when a team peer is struggling?',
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
      'question': 'Two team peers are in conflict. What do you do?',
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
    _pageController = PageController();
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
    _pageController.dispose();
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
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _errorMessage = 'Please fix validation errors in Personal & Business Information.';
        _currentPage = 0;
      });
      _pageController.animateToPage(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      return;
    }

    // Validate all radio questions are answered
    final unanswered =
        _questions.where((q) => _answers[q['field']] == null).toList();
    if (unanswered.isNotEmpty) {
      final firstUnanswered = unanswered.first;
      final index = _questions.indexOf(firstUnanswered);
      final pageIndex = index + 1; // page 0 is personal info

      setState(() {
        _errorMessage = 'Please answer all questions before submitting. Redirecting to first unanswered question...';
      });

      _pageController.animateToPage(
        pageIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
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
        _showResultDialog(data);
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

  void _showResultDialog(dynamic rawData) {
    Map<String, dynamic> result = {};
    if (rawData is Map<String, dynamic>) {
      if (rawData['data'] is Map<String, dynamic>) {
        result = Map<String, dynamic>.from(rawData['data']);
      } else if (rawData['data'] is Map) {
        result = Map<String, dynamic>.from(rawData['data']);
      } else {
        result = Map<String, dynamic>.from(rawData);
      }
    } else if (rawData is Map) {
      result = Map<String, dynamic>.from(rawData);
    }

    final fullName = (result['full_name'] ?? result['fullName'] ?? result['name'] ?? _fullNameController.text).toString().trim();
    final businessName = (result['business_name'] ?? result['businessName'] ?? result['company_name'] ?? _businessNameController.text).toString().trim();
    final email = (result['email'] ?? result['email_id'] ?? _emailController.text).toString().trim();
    final contactNo = (result['contact_no'] ?? result['mobile_number'] ?? result['phone'] ?? _contactController.text).toString().trim();
    
    final level = result['certification_level']?.toString() ??
        result['level']?.toString() ??
        result['certification_tier']?.toString() ??
        result['tier']?.toString() ??
        'Submitted';
        
    final score = result['total_score']?.toString() ?? result['score']?.toString();
    final pct = result['percentage']?.toString() ?? result['percent']?.toString() ?? result['pct']?.toString();
    final rawStatus = (result['status'] ?? 'pending').toString();

    final certificateUrl = _extractCertificateUrl(result);

    final isApproved = rawStatus.toLowerCase() == 'approved' ||
        rawStatus.toLowerCase() == 'passed' ||
        rawStatus.toLowerCase() == 'completed' ||
        rawStatus.toLowerCase() == 'active' ||
        (certificateUrl != null && certificateUrl.isNotEmpty);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColor.background,
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColor.primary.withAlpha(20),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.verified_rounded, color: AppColor.primary, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Submission Complete!',
                style: AppTypography.body.bold.withColor(AppColor.textHeading),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Summary badges row
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColor.primary.withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColor.primary.withAlpha(60)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'LEVEL',
                            style: AppTypography.captionSmall.semiBold.withColor(AppColor.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            level,
                            style: AppTypography.caption.bold.withColor(AppColor.primary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: isApproved ? const Color(0xFF1B7A45).withAlpha(20) : const Color(0xFFE65100).withAlpha(20),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: isApproved ? const Color(0xFF1B7A45).withAlpha(60) : const Color(0xFFE65100).withAlpha(60)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'STATUS',
                            style: AppTypography.captionSmall.semiBold.withColor(AppColor.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isApproved ? 'Approved' : 'Pending Review',
                            style: AppTypography.caption.bold.withColor(isApproved ? const Color(0xFF1B7A45) : const Color(0xFFE65100)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Score & Percentage row if available
              if (score != null || pct != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (score != null)
                      Expanded(
                        child: _resultStatBadge('Total Score', '$score / 100', AppColor.primary),
                      ),
                    if (score != null && pct != null) const SizedBox(width: 8),
                    if (pct != null)
                      Expanded(
                        child: _resultStatBadge('Percentage', '$pct%', const Color(0xFF1565C0)),
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 14),

              // Details section card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColor.borderLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Applicant Summary',
                      style: AppTypography.caption.semiBold.withColor(AppColor.primary),
                    ),
                    const Divider(height: 12),
                    _resultDetailRow('Full Name', fullName.isNotEmpty ? fullName : '—'),
                    _resultDetailRow('Business', businessName.isNotEmpty ? businessName : '—'),
                    _resultDetailRow('Email', email.isNotEmpty ? email : '—'),
                    _resultDetailRow('Contact', contactNo.isNotEmpty ? contactNo : '—'),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Text(
                'Your application has been received. You can track status and view your certificate anytime in history.',
                style: AppTypography.caption.withColor(AppColor.textSecondary),
                textAlign: TextAlign.center,
              ),

              if (certificateUrl != null && certificateUrl.isNotEmpty) ...[
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: () {
                    CertificateViewerDialog.show(
                      context,
                      certificateUrl: certificateUrl,
                      title: 'Leadership Certificate',
                      subtitle: 'Awarded to $fullName ($level)',
                    );
                  },
                  icon: const Icon(Iconsax.award, size: 18, color: Colors.white),
                  label: Text(
                    'View & Download Certificate',
                    style: AppTypography.bodySmall.semiBold.withColor(Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const LeadershipCertificationHistoryScreen(),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColor.primary,
                    side: BorderSide(color: AppColor.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('View History', style: AppTypography.caption.semiBold),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: Text('Done', style: AppTypography.caption.semiBold.withColor(Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultStatBadge(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(50)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTypography.caption.bold.withColor(color),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _resultDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: AppTypography.captionSmall.withColor(AppColor.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.captionSmall.medium.withColor(AppColor.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const totalSteps = 26; // 1 for personal info, 25 for questions
    final isFirstPage = _currentPage == 0;
    final isLastPage = _currentPage == totalSteps - 1;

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
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Intro banner / Progress indicator at the top
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _infoBanner(),
                ),

                // Error message
                if (_errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColor.error.withAlpha(26),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColor.error),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline_rounded, color: AppColor.error, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppTypography.caption.medium.withColor(AppColor.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // PageView with cards
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (page) {
                      setState(() {
                        _currentPage = page;
                      });
                    },
                    itemCount: totalSteps,
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: _buildCardForIndex(index),
                      );
                    },
                  ),
                ),

                // Navigation and indicator bar at the bottom
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Previous button
                      TextButton(
                        onPressed: isFirstPage
                            ? null
                            : () {
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColor.primary,
                          disabledForegroundColor: AppColor.textTertiary,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.arrow_back_ios_rounded, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              'Previous',
                              style: AppTypography.caption.semiBold,
                            ),
                          ],
                        ),
                      ),

                      // Step indicator e.g. "Step 1 of 26"
                      Text(
                        'Step ${_currentPage + 1} of $totalSteps',
                        style: AppTypography.caption.medium
                            .withColor(AppColor.textSecondary),
                      ),

                      // Next or Submit button
                      ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () {
                                if (isLastPage) {
                                  _handleSubmit();
                                } else {
                                  // If moving from personal info page, validate first
                                  if (isFirstPage) {
                                    if (!_formKey.currentState!.validate()) {
                                      return;
                                    }
                                  }
                                  _pageController.nextPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppColor.primary.withAlpha(153),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                        ),
                        child: _isLoading && isLastPage
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.0,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isLastPage ? 'Submit' : 'Next',
                                    style: AppTypography.caption.semiBold
                                        .withColor(Colors.white),
                                  ),
                                  if (!isLastPage) ...[
                                    const SizedBox(width: 4),
                                    const Icon(Icons.arrow_forward_ios_rounded,
                                        size: 16, color: Colors.white),
                                  ],
                                ],
                              ),
                      ),
                    ],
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
    final answeredCount = _answers.values.where((v) => v != null && v.isNotEmpty).length;
    final progress = answeredCount / 25.0;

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Leadership Certification',
                      style: AppTypography.body.semiBold
                          .withColor(AppColor.textHeading),
                    ),
                    Text(
                      '$answeredCount of 25 filled',
                      style: AppTypography.caption.semiBold
                          .withColor(AppColor.primary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: AppColor.primary.withAlpha(26),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardForIndex(int index) {
    if (index == 0) {
      // Personal & Business Info card
      return _sectionCard(
        title: 'Personal & Business Information',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
      );
    } else {
      // Question card
      final qIndex = index - 1;
      final q = _questions[qIndex];

      // Determine section title based on question index
      const sectionTitles = [
        'Leadership Mindset',
        'Team & Communication',
        'Conflict & Culture',
        'Community & Growth',
        'Vision & Values',
      ];
      final sectionIndex = qIndex ~/ 5;
      final sectionTitle = sectionIndex < sectionTitles.length
          ? sectionTitles[sectionIndex]
          : 'Section ${sectionIndex + 1}';

      return _sectionCard(
        title: 'Section ${sectionIndex + 1}: $sectionTitle',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _radioQuestion(
              field: q['field'] as String,
              questionText: q['question'] as String,
              options: List<String>.from(q['options'] as List),
              questionNumber: qIndex + 1,
            ),
          ],
        ),
      );
    }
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
        const SizedBox(height: 12),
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
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
      child: SingleChildScrollView(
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

  String? _extractCertificateUrl(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      final directKeys = ['certificate_url', 'certificate_path', 'certificate_file', 'pdf_url', 'certificate'];
      for (final key in directKeys) {
        final value = data[key];
        if (value is String && value.isNotEmpty) {
          return _normalizeUrl(value);
        }
        if (value is Map) {
          final nestedUrl = _extractCertificateUrl(value);
          if (nestedUrl != null && nestedUrl.isNotEmpty) {
            return nestedUrl;
          }
        }
      }
    } else if (data is String && data.isNotEmpty) {
      return _normalizeUrl(data);
    }
    return null;
  }

  String _normalizeUrl(String url) {
    var raw = url.trim();
    if (raw.isEmpty) return '';
    if (raw.startsWith('http://')) {
      raw = raw.replaceFirst('http://', 'https://');
    }
    if (raw.startsWith('https://')) {
      return raw;
    }
    final isLocalPath = raw.startsWith('file://') ||
        raw.startsWith('/data/') ||
        raw.startsWith('/var/') ||
        raw.startsWith('/private/') ||
        raw.startsWith('/storage/emulated/') ||
        raw.startsWith('/storage/self/');
    if (isLocalPath) {
      return raw;
    }
    final baseUrl = MediaUrlUtils.baseUrl;
    if (raw.startsWith('/')) {
      return '$baseUrl$raw';
    }
    return '$baseUrl/$raw';
  }
}
