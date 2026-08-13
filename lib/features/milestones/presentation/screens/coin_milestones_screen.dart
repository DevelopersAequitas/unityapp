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
import '../../domain/entities/milestone_entity.dart';
import '../widgets/badge_detail_card.dart';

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
      context.read<MilestoneBloc>().add(
        FetchMilestonesEvent(userId: _resolvedUserId!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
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
                    context.read<MilestoneBloc>().add(
                      FetchMilestonesEvent(userId: _resolvedUserId!),
                    );
                  }
                },
              );
            }

            final latest = state.latestMilestone;
            final coinsBadges = latest?.coinsBadges ?? [];
            final lifeImpactBadges = latest?.lifeImpactBadges ?? [];
            final memberIntroBadges = latest?.memberIntroBadges ?? [];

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
              child: Column(
                children: [
                  if (latest != null &&
                      (latest.currentMilestone != null ||
                          latest.nextMilestone != null ||
                          latest.currentCoinsBalance > 0))
                    // MilestoneProgressHeader(latest: latest),
                    Container(
                      color: Colors.white,
                      child: TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        labelColor: AppColor.primary,
                        unselectedLabelColor: AppColor.textSecondary,
                        indicatorColor: AppColor.primary,
                        labelStyle: AppTypography.labelSmall.bold,
                        unselectedLabelStyle: AppTypography.labelSmall,
                        tabs: [
                          Tab(
                            text: 'Lives Impacted (${lifeImpactBadges.length})',
                          ),
                          Tab(
                            text:
                                'Peers Introduced (${memberIntroBadges.length})',
                          ),
                          Tab(text: 'Coins Earned (${coinsBadges.length})'),
                        ],
                      ),
                    ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // 1. Lives Impacted Badges
                        _buildBadgeList(
                          badges: lifeImpactBadges,
                          emptyMsg: 'No Lives Impacted badges earned yet.',
                        ),
                        // 2. Peers Introduced Badges
                        _buildBadgeList(
                          badges: memberIntroBadges,
                          emptyMsg: 'No Peers Introduced badges earned yet.',
                        ),
                        // 3. Coins Earned Badges
                        _buildBadgeList(
                          badges: coinsBadges,
                          emptyMsg: 'No Coins Earned badges earned yet.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBadgeList({
    required List<BadgeDetailEntity> badges,
    required String emptyMsg,
  }) {
    if (badges.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Text(
            emptyMsg,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: badges.map((b) => BadgeDetailCard(badge: b)).toList(),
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
          ShimmerContainer(
            width: double.infinity,
            height: 160,
            borderRadius: 16,
          ),
          SizedBox(height: 16),
          ShimmerContainer(
            width: double.infinity,
            height: 80,
            borderRadius: 12,
          ),
          SizedBox(height: 12),
          ShimmerContainer(
            width: double.infinity,
            height: 80,
            borderRadius: 12,
          ),
        ],
      ),
    );
  }
}
