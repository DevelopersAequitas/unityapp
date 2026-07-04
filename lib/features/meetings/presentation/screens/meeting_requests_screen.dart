import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import '../bloc/meeting_bloc.dart';
import '../bloc/meeting_event.dart';
import '../bloc/meeting_state.dart';

class MeetingRequestsScreen extends StatelessWidget {
  const MeetingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: SharedAppBar(
        title: Text('Meeting Requests', style: AppTypography.title.bold),
      ),
      body: BlocConsumer<MeetingBloc, MeetingState>(
        listener: (context, state) {
          if (state.successMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.successMessage!)));
            context.read<MeetingBloc>().add(const FetchPendingMeetingsEvent(page: 1));
          } else if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error!), backgroundColor: AppColor.error));
          }
        },
        builder: (context, state) {
          if (state.isPendingLoading && state.pendingMeetings.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final meetings = state.pendingMeetings;
          if (meetings.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text('No pending meeting requests', style: AppTypography.titleSmall),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: meetings.length,
            itemBuilder: (context, index) {
              final meeting = meetings[index];
              return _SimpleMeetingRequestTile(meeting: meeting);
            },
          );
        },
      ),
    );
  }
}

class _SimpleMeetingRequestTile extends StatelessWidget {
  final dynamic meeting; 
  const _SimpleMeetingRequestTile({required this.meeting});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            meeting.requester.name,
            style: AppTypography.titleSmall.bold,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(meeting.requester.companyName ?? 'Independent', style: AppTypography.bodySmall),
          const SizedBox(height: 8),
          if (meeting.message.isNotEmpty) ...[
            Text(meeting.message, style: AppTypography.bodySmall),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.read<MeetingBloc>().add(RejectMeetingEvent(meeting.id)),
                  style: OutlinedButton.styleFrom(foregroundColor: AppColor.error),
                  child: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => context.read<MeetingBloc>().add(AcceptMeetingEvent(meeting.id)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColor.primary),
                  child: const Text('Accept'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
