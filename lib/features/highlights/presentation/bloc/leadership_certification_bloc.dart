import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/highlights/domain/usecases/get_leadership_certification_questions_usecase.dart';
import 'package:unity/features/highlights/domain/usecases/submit_leadership_certification_usecase.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_event.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_state.dart';

class LeadershipCertificationBloc
    extends Bloc<LeadershipCertificationEvent, LeadershipCertificationState> {
  final GetLeadershipCertificationQuestionsUseCase getQuestionsUseCase;
  final SubmitLeadershipCertificationUseCase submitCertificationUseCase;
  final ApiService _apiService = ApiService();
  final AuthStorage _authStorage = AuthStorage();

  LeadershipCertificationBloc({
    required this.getQuestionsUseCase,
    required this.submitCertificationUseCase,
  }) : super(const LeadershipCertificationState()) {
    on<LoadLeadershipQuestionsEvent>(_onLoadQuestions);
    on<AnswerLeadershipQuestionEvent>(_onAnswerQuestion);
    on<ChangeLeadershipPageEvent>(_onChangePage);
    on<SubmitLeadershipCertificationEvent>(_onSubmitCertification);
  }

  Future<void> _onLoadQuestions(
    LoadLeadershipQuestionsEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) async {
    emit(state.copyWith(status: LeadershipCertificationStatus.loadingQuestions));
    
    try {
      // 1. Check Eligibility
      var userId = await _authStorage.getUserId();
      if (userId == null || userId.isEmpty) {
        final profileRes = await _apiService.get(ApiEndpoints.profile, requiresAuth: true);
        if (profileRes.statusCode == 200) {
          final pBody = jsonDecode(profileRes.body);
          final pData = pBody['data'] ?? pBody;
          if (pData is Map && pData['id'] != null) {
            userId = pData['id'].toString();
            await _authStorage.saveUserId(userId);
          }
        }
      }

      bool isEligible = true;
      String? ineligibilityReason;

      if (userId != null && userId.isNotEmpty) {
        final response = await _apiService.get(
          ApiEndpoints.userCertifications(userId),
          requiresAuth: true,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final body = jsonDecode(response.body);
          if ((body['status'] == true || body['success'] == true) && body['data'] != null) {
            final data = body['data'];
            final list = <Map<String, dynamic>>[];
            if (data is List) {
              for (final item in data) {
                if (item is Map) list.add(Map<String, dynamic>.from(item));
              }
            } else if (data is Map) {
              list.add(Map<String, dynamic>.from(data));
            }

            final filtered = list.where((item) {
              final type = item['certification_type']?.toString().toLowerCase();
              return type == null || type.isEmpty || type == 'leadership';
            }).toList();

            bool hasApproved = false;
            bool hasPending = false;
            int rejectCount = 0;

            for (var sub in filtered) {
              final rawStatus = (sub['status'] ?? 'new').toString().toLowerCase();
              final isApproved = rawStatus == 'approved' ||
                  rawStatus == 'passed' ||
                  rawStatus == 'completed' ||
                  rawStatus == 'active';

              if (isApproved) {
                hasApproved = true;
              } else if (rawStatus.contains('reject')) {
                rejectCount++;
              } else {
                hasPending = true;
              }
            }

            if (hasApproved) {
              isEligible = false;
              ineligibilityReason = 'Your leadership certification request is already approved.';
            } else if (hasPending) {
              isEligible = false;
              ineligibilityReason = 'Your leadership certification request is currently pending.';
            } else if (rejectCount >= 3) {
              isEligible = false;
              ineligibilityReason = 'You have reached the maximum number of attempts.';
            }
          }
        }
      }

      if (!isEligible) {
        emit(state.copyWith(
          status: LeadershipCertificationStatus.ready,
          isEligible: false,
          ineligibilityReason: ineligibilityReason,
        ));
        return;
      }

      // 2. Load Questions if Eligible
      final questions = await getQuestionsUseCase();
      emit(state.copyWith(
        status: LeadershipCertificationStatus.ready,
        questions: questions,
        isEligible: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LeadershipCertificationStatus.ready,
        errorMessage: 'Failed to load data: ${e.toString()}',
      ));
    }
  }

  void _onAnswerQuestion(
    AnswerLeadershipQuestionEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) {
    final updatedAnswers = Map<String, String>.from(state.answers);
    updatedAnswers[event.field] = event.answer;
    emit(state.copyWith(answers: updatedAnswers));
  }

  void _onChangePage(
    ChangeLeadershipPageEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) {
    emit(state.copyWith(currentPage: event.pageIndex));
  }

  Future<void> _onSubmitCertification(
    SubmitLeadershipCertificationEvent event,
    Emitter<LeadershipCertificationState> emit,
  ) async {
    emit(state.copyWith(
      status: LeadershipCertificationStatus.submitting,
      errorMessage: null,
    ));

    try {
      final result = await submitCertificationUseCase(
        fullName: event.fullName,
        businessName: event.businessName,
        email: event.email,
        contactNo: event.contactNo,
        answers: state.answers,
      );

      emit(state.copyWith(
        status: LeadershipCertificationStatus.success,
        result: result,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: LeadershipCertificationStatus.error,
        errorMessage: e.toString().replaceAll('Exception:', '').trim(),
      ));
    }
  }
}
