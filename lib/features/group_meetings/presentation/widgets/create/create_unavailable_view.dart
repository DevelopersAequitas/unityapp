import 'package:flutter/material.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/services/activity_limits_service.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_error_view.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../bloc/create_group_meeting_state.dart';

/// Loading the settings, failing to, or not being allowed to create.
class CreateUnavailableView extends StatelessWidget {
  final CreateGroupMeetingState state;
  final VoidCallback onRetry;

  /// Set when the free plan has no group meetings left.
  final ActivityLimit? limit;

  const CreateUnavailableView({
    super.key,
    required this.state,
    required this.onRetry,
    this.limit,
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
    // The words come from the server, where admins change them.
    final upgrade = limit?.upgrade;
    final needsUpgrade = limit != null || config.upgradeRequired;
    final message =
        upgrade?.message ??
        config.createMessage ??
        'You cannot create a group meeting right now.';
    final p = PlannerPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (upgrade != null && upgrade.title.isNotEmpty) ...[
              Text(
                upgrade.title,
                textAlign: TextAlign.center,
                style: AppTypography.titleMedium.copyWith(color: p.textPrimary),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
            ),
            if (needsUpgrade) ...[
              const SizedBox(height: 24),
              PrimaryPillButton(
                label: upgrade?.cta.isNotEmpty == true
                    ? upgrade!.cta
                    : 'View Membership',
                showArrow: false,
                onPressed: () async {
                  await Navigator.pushNamed(
                    context,
                    AppRoutes.membershipPaywall,
                    arguments: {'upgrade': ?upgrade?.toMap()},
                  );
                  await ActivityLimitsService.instance.refresh();
                  onRetry();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
