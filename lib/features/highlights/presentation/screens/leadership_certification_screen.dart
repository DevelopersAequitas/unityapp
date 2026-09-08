import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/highlights/data/datasources/leadership_certification_remote_datasource.dart';
import 'package:unity/features/highlights/data/repositories_impl/leadership_certification_repository_impl.dart';
import 'package:unity/features/highlights/domain/usecases/get_leadership_certification_questions_usecase.dart';
import 'package:unity/features/highlights/domain/usecases/submit_leadership_certification_usecase.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_bloc.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_event.dart';
import 'package:unity/features/highlights/presentation/bloc/leadership_certification_state.dart';
import 'package:unity/features/highlights/presentation/screens/leadership_certification_history_screen.dart';
import 'package:unity/features/highlights/presentation/widgets/leadership_info_banner.dart';
import 'package:unity/features/highlights/presentation/widgets/leadership_navigation_bar.dart';
import 'package:unity/features/highlights/presentation/widgets/leadership_personal_info_card.dart';
import 'package:unity/features/highlights/presentation/widgets/leadership_question_card.dart';
import 'package:unity/features/highlights/presentation/widgets/leadership_result_dialog.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/form_discard_barrier.dart';

class LeadershipCertificationScreen extends StatelessWidget {
  final ProfileEntity? profile;

  const LeadershipCertificationScreen({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    final remoteDataSource = LeadershipCertificationRemoteDataSourceImpl();
    final repository = LeadershipCertificationRepositoryImpl(
      remoteDataSource: remoteDataSource,
    );

    return BlocProvider(
      create: (context) => LeadershipCertificationBloc(
        getQuestionsUseCase: GetLeadershipCertificationQuestionsUseCase(
          repository,
        ),
        submitCertificationUseCase: SubmitLeadershipCertificationUseCase(
          repository,
        ),
      )..add(const LoadLeadershipQuestionsEvent()),
      child: _LeadershipCertificationView(profile: profile),
    );
  }
}

class _LeadershipCertificationView extends StatefulWidget {
  final ProfileEntity? profile;

  const _LeadershipCertificationView({this.profile});

  @override
  State<_LeadershipCertificationView> createState() =>
      _LeadershipCertificationViewState();
}

class _LeadershipCertificationViewState
    extends State<_LeadershipCertificationView> {
  final _formKey = GlobalKey<FormState>();
  late final PageController _pageController;

  final _fullNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();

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

  bool _hasUnsavedChanges(LeadershipCertificationState state) {
    return _fullNameController.text.trim().isNotEmpty ||
        _businessNameController.text.trim().isNotEmpty ||
        state.answers.values.any((v) => v.isNotEmpty);
  }

  void _validateAndSubmit(
    BuildContext context,
    LeadershipCertificationState state,
  ) {
    if (!_formKey.currentState!.validate()) {
      AppSnackBar.showError(
        context,
        'Please fix validation errors in Personal & Business Information.',
      );
      _goToPage(0);
      return;
    }

    final unanswered = state.questions
        .where(
          (q) =>
              state.answers[q.field] == null || state.answers[q.field]!.isEmpty,
        )
        .toList();

    if (unanswered.isNotEmpty) {
      final firstUnansweredIndex = state.questions.indexOf(unanswered.first);
      AppSnackBar.showWarning(
        context,
        'Please answer all questions before submitting.',
      );
      _goToPage(firstUnansweredIndex + 1);
      return;
    }

    context.read<LeadershipCertificationBloc>().add(
      SubmitLeadershipCertificationEvent(
        fullName: _fullNameController.text.trim(),
        businessName: _businessNameController.text.trim(),
        email: _emailController.text.trim(),
        contactNo: _contactController.text.trim(),
      ),
    );
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Widget _buildIneligibilityView(String reason) {
    final isPending = reason.toLowerCase().contains('pending');
    final isApproved = reason.toLowerCase().contains('approved');
    
    IconData icon = Icons.info_outline_rounded;
    Color iconColor = AppColor.primary;
    String titleText = 'Application Status';
    
    if (isPending) {
      icon = Icons.pending_actions_rounded;
      iconColor = AppColor.warning;
      titleText = 'Application Pending';
    } else if (isApproved) {
      icon = Icons.check_circle_outline_rounded;
      iconColor = AppColor.success;
      titleText = 'Application Approved';
    } else {
      icon = Icons.block_rounded;
      iconColor = AppColor.error;
      titleText = 'Not Eligible';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: iconColor),
            const SizedBox(height: 16),
            Text(
              titleText,
              style: AppTypography.h3.withColor(AppColor.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              reason,
              style: AppTypography.body.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColor.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Go Back',
                style: AppTypography.button.withColor(AppColor.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      LeadershipCertificationBloc,
      LeadershipCertificationState
    >(
      listener: (context, state) {
        if (state.status == LeadershipCertificationStatus.success &&
            state.result != null) {
          LeadershipResultDialog.show(
            context,
            result: state.result!,
            onDismiss: () {
              if (mounted) Navigator.pop(context, true);
            },
          );
        } else if (state.status == LeadershipCertificationStatus.error &&
            state.errorMessage != null) {
          AppSnackBar.showError(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final totalPages = 1 + state.questions.length;

        return FormDiscardBarrier(
          hasUnsavedChanges: () => state.isEligible ? _hasUnsavedChanges(state) : false,
          child: Scaffold(
            backgroundColor: AppColor.background,
            appBar: SharedAppBar(
              titleText: 'Leadership Certificate',
              actions: [
                IconButton(
                  icon: const Icon(Icons.history_rounded, size: 24),
                  tooltip: 'History',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const LeadershipCertificationHistoryScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
            bottomNavigationBar: (!state.isEligible || state.isLoadingQuestions) ? null : LeadershipNavigationBar(
              currentPage: state.currentPage,
              totalPages: totalPages,
              isSubmitting: state.isSubmitting,
              onPrevious: () {
                if (state.currentPage > 0) {
                  _goToPage(state.currentPage - 1);
                }
              },
              onNext: () {
                if (state.currentPage == 0 &&
                    !_formKey.currentState!.validate()) {
                  return;
                }
                if (state.currentPage < totalPages - 1) {
                  _goToPage(state.currentPage + 1);
                }
              },
              onSubmit: () => _validateAndSubmit(context, state),
            ),
            body: state.isLoadingQuestions
                ? Center(
                    child: CircularProgressIndicator(color: AppColor.primary),
                  )
                : !state.isEligible
                    ? _buildIneligibilityView(state.ineligibilityReason ?? 'You are not eligible to apply.')
                    : Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: LeadershipInfoBanner(
                            answeredCount: state.answeredCount,
                            totalCount: state.questions.length,
                            progress: state.progress,
                          ),
                        ),
                        Expanded(
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: totalPages,
                            onPageChanged: (index) {
                              context
                                  .read<LeadershipCertificationBloc>()
                                  .add(ChangeLeadershipPageEvent(index));
                            },
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return SingleChildScrollView(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: LeadershipPersonalInfoCard(
                                    fullNameController:
                                        _fullNameController,
                                    businessNameController:
                                        _businessNameController,
                                    emailController: _emailController,
                                    contactController:
                                        _contactController,
                                  ),
                                );
                              }

                              final questionIndex = index - 1;
                              final question = state.questions[questionIndex];
                              final selectedAnswer =
                                  state.answers[question.field];

                              return SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: LeadershipQuestionCard(
                                  questionIndex: index,
                                  totalQuestions: state.questions.length,
                                  question: question,
                                  selectedAnswer: selectedAnswer,
                                  onSelectAnswer: (answer) {
                                    context
                                        .read<LeadershipCertificationBloc>()
                                        .add(
                                          AnswerLeadershipQuestionEvent(
                                            field: question.field,
                                            answer: answer,
                                          ),
                                        );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        );
      },
    );
  }
}
