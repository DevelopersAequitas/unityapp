import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/features/requirements/presentation/screens/requirement_form_screen.dart';
import '../bloc/requirement_bloc.dart';
import '../bloc/requirement_event.dart';
import '../bloc/requirement_state.dart';
import '../widgets/my_requirement_card.dart';

class MyRequirementsScreen extends StatefulWidget {
  const MyRequirementsScreen({super.key});

  @override
  State<MyRequirementsScreen> createState() => _MyRequirementsScreenState();
}

class _MyRequirementsScreenState extends State<MyRequirementsScreen> {
  @override
  void initState() {
    super.initState();
    _fetchRequirements();
  }

  void _fetchRequirements() {
    context.read<RequirementBloc>().add(FetchMyRequirementsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RequirementBloc, RequirementState>(
      builder: (context, state) {
        int openCount = 0;
        int completedCount = 0;

        if (state is MyRequirementsLoaded) {
          openCount = state.requirements
              .where((r) => r.status.toLowerCase() == 'open')
              .length;
          completedCount = state.requirements
              .where((r) => r.status.toLowerCase() == 'completed')
              .length;
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: AppColor.backgroundLight,
            appBar: SharedAppBar(
              title: const Text('My Requirements'),
              bottom: TabBar(
                tabs: [
                  Tab(text: 'Open ($openCount)'),
                  Tab(text: 'Completed ($completedCount)'),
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
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const RequirementFormScreen()),
                );
                if (result == true) {
                  _fetchRequirements();
                }
              },
              backgroundColor: AppColor.buttonbackgroundcolor,
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text('Add New', style: AppTypography.button.withColor(Colors.white)),
            ),
            body: BlocConsumer<RequirementBloc, RequirementState>(
              listener: (context, state) {
                if (state is RequirementSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(state.message)),
                  );
                } else if (state is RequirementError) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: AppColor.error,
                    ),
                  );
                }
              },
              builder: (context, state) {
                if (state is RequirementLoading && state is! MyRequirementsLoaded) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is RequirementError && state is! MyRequirementsLoaded) {
                  return ErrorStateView(
                    errorMessage: state.message,
                    screenName: 'My Requirements',
                    onRetry: _fetchRequirements,
                  );
                }

                if (state is MyRequirementsLoaded) {
                  final openRequirements = state.requirements
                      .where((r) => r.status.toLowerCase() == 'open')
                      .toList();
                  final completedRequirements = state.requirements
                      .where((r) => r.status.toLowerCase() == 'completed')
                      .toList();

                  return TabBarView(
                    children: [
                      _buildRequirementList(openRequirements, 'No open requirements'),
                      _buildRequirementList(completedRequirements, 'No completed requirements'),
                    ],
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildRequirementList(List requirements, String emptyMessage) {
    if (requirements.isEmpty) {
      return Center(
        child: Text(emptyMessage, style: AppTypography.body.withColor(AppColor.textSecondary)),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _fetchRequirements(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: requirements.length,
        itemBuilder: (context, index) {
          final requirement = requirements[index];
          return MyRequirementCard(
            requirement: requirement,
            onComplete: requirement.status.toLowerCase() == 'open'
                ? () => context.read<RequirementBloc>().add(CompleteRequirementEvent(requirement.id))
                : null,
          );
        },
      ),
    );
  }
}
