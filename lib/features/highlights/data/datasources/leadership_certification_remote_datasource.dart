import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/highlights/data/models/certification_question_model.dart';
import 'package:unity/features/highlights/data/models/leadership_certification_result_model.dart';
import 'package:unity/features/highlights/data/models/leadership_certification_submission_model.dart';
import 'package:unity/services/api_service.dart';

abstract class LeadershipCertificationRemoteDataSource {
  Future<List<CertificationQuestionModel>> getQuestions();
  Future<LeadershipCertificationResultModel> submitCertification(
    LeadershipCertificationSubmissionModel submission,
  );
}

class LeadershipCertificationRemoteDataSourceImpl
    implements LeadershipCertificationRemoteDataSource {
  final ApiService apiService;

  LeadershipCertificationRemoteDataSourceImpl({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  static const List<Map<String, dynamic>> defaultQuestionsJson = [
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
  Future<List<CertificationQuestionModel>> getQuestions() async {
    try {
      final response = await apiService.get(
        ApiEndpoints.leadershipCertificationQuestions,
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final dynamic rawList = body['data'] ?? body['questions'] ?? body;
        if (rawList is List && rawList.isNotEmpty) {
          return rawList
              .map((item) => CertificationQuestionModel.fromJson(
                    Map<String, dynamic>.from(item as Map),
                  ))
              .toList();
        }
      }
    } catch (_) {
      // Fallback to pre-defined 25 canonical leadership questions
    }

    return defaultQuestionsJson
        .map((item) => CertificationQuestionModel.fromJson(item))
        .toList();
  }

  @override
  Future<LeadershipCertificationResultModel> submitCertification(
    LeadershipCertificationSubmissionModel submission,
  ) async {
    final response = await apiService.post(
      ApiEndpoints.leadershipCertification,
      body: submission.toJson(),
      requiresAuth: true,
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        body['status'] == true) {
      final dynamic rawData = body['data'] ?? body;
      return LeadershipCertificationResultModel.fromJson(
        Map<String, dynamic>.from(rawData as Map),
      );
    } else {
      final message = body['message'] ?? body['error'] ?? 'Submission failed';
      throw Exception(message);
    }
  }
}
