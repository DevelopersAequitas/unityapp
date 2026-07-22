import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/shared_widgets/error_state_view.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import '../bloc/milestone_bloc.dart';
import '../bloc/milestone_event.dart';
import '../bloc/milestone_state.dart';
import '../widgets/milestone_history_card.dart';
import '../widgets/milestone_progress_header.dart';

class CoinMilestonesScreen extends StatelessWidget {
  final String? userId;

  const CoinMilestonesScreen({super.key, this.userId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<MilestoneBloc>(
      create: (context) => MilestoneBloc.create(),
      child: _CoinMilestonesView(userId: userId),
    );
  }
}

class _CoinMilestonesView extends StatefulWidget {
  final String? userId;

  const _CoinMilestonesView({this.userId});

  @override
  State<_CoinMilestonesView> createState() => _CoinMilestonesViewState();
}

class _CoinMilestonesViewState extends State<_CoinMilestonesView> {
  String? _resolvedUserId;

  @override
  void initState() {
    super.initState();
    _initUserId();
  }

  Future<void> _initUserId() async {
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      _resolvedUserId = widget.userId;
    } else {
      final authStorage = AuthStorage();
      _resolvedUserId = await authStorage.getUserId();
    }
    if (mounted && _resolvedUserId != null) {
      context
          .read<MilestoneBloc>()
          .add(FetchMilestonesEvent(userId: _resolvedUserId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.backgroundLight,
      appBar: const SharedAppBar(
        titleText: 'My Badges',
        useRoundedCorners: false,
      ),
      body: BlocBuilder<MilestoneBloc, MilestoneState>(
        builder: (context, state) {
          if (state.status == MilestoneStatus.loading &&
              state.latestMilestone == null) {
            return const _LoadingView();
          }

          if (state.status == MilestoneStatus.failure &&
              state.latestMilestone == null) {
            return ErrorStateView(
              errorMessage: state.errorMessage ?? 'Failed to load badges',
              screenName: 'My Badges',
              onRetry: () {
                if (_resolvedUserId != null) {
                  context
                      .read<MilestoneBloc>()
                      .add(FetchMilestonesEvent(userId: _resolvedUserId!));
                }
              },
            );
          }

          final latest = state.latestMilestone;
          final history = state.history;

          return RefreshIndicator(
            onRefresh: () async {
              if (_resolvedUserId != null) {
                context.read<MilestoneBloc>().add(
                      FetchMilestonesEvent(
                        userId: _resolvedUserId!,
                        isRefresh: true,
                      ),
                    );
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (latest != null) MilestoneProgressHeader(latest: latest),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(
                    'Unlocked Badges & Milestones',
                    style: AppTypography.title.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (history.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Center(
                      child: Text(
                        'No badges unlocked yet.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ...history.map((item) => MilestoneHistoryCard(item: item)),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: const [
          ShimmerContainer(width: double.infinity, height: 160, borderRadius: 16),
          SizedBox(height: 16),
          ShimmerContainer(width: double.infinity, height: 80, borderRadius: 12),
          SizedBox(height: 12),
          ShimmerContainer(width: double.infinity, height: 80, borderRadius: 12),
        ],
      ),
    );
  }
}
