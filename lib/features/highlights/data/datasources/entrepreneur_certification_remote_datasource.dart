import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/highlights/data/models/certification_question_model.dart';
import 'package:unity/features/highlights/data/models/entrepreneur_certification_result_model.dart';
import 'package:unity/features/highlights/data/models/entrepreneur_certification_submission_model.dart';
import 'package:unity/services/api_service.dart';

abstract class EntrepreneurCertificationRemoteDataSource {
  Future<List<CertificationQuestionModel>> getQuestions();
  Future<EntrepreneurCertificationResultModel> submitCertification(
    EntrepreneurCertificationSubmissionModel submission,
  );
}

class EntrepreneurCertificationRemoteDataSourceImpl
    implements EntrepreneurCertificationRemoteDataSource {
  final ApiService apiService;

  EntrepreneurCertificationRemoteDataSourceImpl({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  static const List<Map<String, dynamic>> defaultQuestionsJson = [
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
  Future<List<CertificationQuestionModel>> getQuestions() async {
    try {
      final response = await apiService.get(
        ApiEndpoints.entrepreneurCertificationQuestions,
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
      // Fallback to pre-defined 25 canonical certification questions
    }

    return defaultQuestionsJson
        .map((item) => CertificationQuestionModel.fromJson(item))
        .toList();
  }

  @override
  Future<EntrepreneurCertificationResultModel> submitCertification(
    EntrepreneurCertificationSubmissionModel submission,
  ) async {
    final response = await apiService.post(
      ApiEndpoints.entrepreneurCertification,
      body: submission.toJson(),
      requiresAuth: true,
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        body['status'] == true) {
      final dynamic rawData = body['data'] ?? body;
      return EntrepreneurCertificationResultModel.fromJson(
        Map<String, dynamic>.from(rawData as Map),
      );
    } else {
      final message = body['message'] ?? body['error'] ?? 'Submission failed';
      throw Exception(message);
    }
  }
}
