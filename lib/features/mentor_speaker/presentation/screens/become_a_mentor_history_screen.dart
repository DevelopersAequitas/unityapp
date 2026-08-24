import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../bloc/mentor_bloc.dart';
import '../bloc/mentor_event.dart';
import '../bloc/mentor_state.dart';
import '../widgets/mentor_application_card.dart';

class BecomeAMentorHistoryScreen extends StatefulWidget {
  const BecomeAMentorHistoryScreen({super.key});

  @override
  State<BecomeAMentorHistoryScreen> createState() =>
      _BecomeAMentorHistoryScreenState();
}

class _BecomeAMentorHistoryScreenState extends State<BecomeAMentorHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<MentorBloc>().add(const FetchMentorSubmissionsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'Mentor Submissions',
      ),
      body: BlocBuilder<MentorBloc, MentorState>(
        builder: (context, state) {
          if (state.isLoadingHistory) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.submissions.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<MentorBloc>().add(const FetchMentorSubmissionsEvent());
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.submissions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = state.submissions[index];
                return MentorApplicationCard(submission: item);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 64,
              color: AppColor.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No Mentor Submissions Yet',
              style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Your submitted mentor applications will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
