import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_error_view.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../bloc/create_group_meeting_state.dart';

/// Loading the settings, failing to, or not being allowed to create.
class CreateUnavailableView extends StatelessWidget {
  final CreateGroupMeetingState state;
  final VoidCallback onRetry;

  const CreateUnavailableView({
    super.key,
    required this.state,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (state.configError != null) {
      return Center(
        child: AppErrorView(message: state.configError, onRetry: onRetry),
      );
    }
    final config = state.config;
    if (config == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          config.createMessage ??
              'You cannot create a group meeting right now.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyLarge.copyWith(
            color: PlannerPalette.of(context).textSecondary,
          ),
        ),
      ),
    );
  }
}
