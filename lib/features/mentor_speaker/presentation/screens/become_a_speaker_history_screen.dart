import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../bloc/speaker_bloc.dart';
import '../bloc/speaker_event.dart';
import '../bloc/speaker_state.dart';
import '../widgets/speaker_application_card.dart';

class BecomeASpeakerHistoryScreen extends StatefulWidget {
  const BecomeASpeakerHistoryScreen({super.key});

  @override
  State<BecomeASpeakerHistoryScreen> createState() =>
      _BecomeASpeakerHistoryScreenState();
}

class _BecomeASpeakerHistoryScreenState
    extends State<BecomeASpeakerHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SpeakerBloc>().add(const FetchSpeakerSubmissionsEvent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'Speaker Submissions',
      ),
      body: BlocBuilder<SpeakerBloc, SpeakerState>(
        builder: (context, state) {
          if (state.isLoadingHistory) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.submissions.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              context
                  .read<SpeakerBloc>()
                  .add(const FetchSpeakerSubmissionsEvent());
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.submissions.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = state.submissions[index];
                return SpeakerApplicationCard(submission: item);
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
              Icons.mic_none_outlined,
              size: 64,
              color: AppColor.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No Speaker Submissions Yet',
              style: AppTypography.headingMedium.withColor(AppColor.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Your submitted speaker applications will appear here.',
              textAlign: TextAlign.center,
              style: AppTypography.body.withColor(AppColor.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
