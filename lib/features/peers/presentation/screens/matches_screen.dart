import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/paywall_gate_helper.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../bloc/matches_bloc.dart';
import '../bloc/matches_event.dart';
import '../bloc/matches_state.dart';
import '../widgets/match_discovery_card.dart';

class MatchesScreen extends StatefulWidget {
  final bool isTab;
  final bool hasHomeBottomNav;
  const MatchesScreen({
    super.key,
    this.isTab = false,
    this.hasHomeBottomNav = false,
  });

  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  final CardSwiperController _controller = CardSwiperController();
  bool _isFinished = false;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<MatchesBloc>();
    if (bloc.state.status == MatchesStatus.initial) {
      bloc.add(const MatchesFetchRequested());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.lightScaffoldBg,
      appBar: widget.isTab
          ? null
          : AppCommonBar(
              title: 'Discovery',
              showBack: true,
              showSearch: false,
              showNotifications: false,
              showProfile: false,
              onBackTap: () => Navigator.pop(context),
            ),
      body: AppGradientBackground(
        child: ResponsiveContainer(
          child: BlocBuilder<MatchesBloc, MatchesState>(
            builder: (context, state) {
              if (state.status == MatchesStatus.loading &&
                  state.matches.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColor.primaryBlue,
                  ),
                );
              }

              if (state.status == MatchesStatus.failure &&
                  state.matches.isEmpty) {
                return AppErrorView(
                  title: 'Unable to Load Matches',
                  message: state.errorMessage,
                  onRetry: () => context.read<MatchesBloc>().add(
                    const MatchesFetchRequested(),
                  ),
                  screenName: 'Peer Matches',
                );
              }

              final matches = state.matches;

              return (matches.isEmpty || _isFinished)
                  ? _buildCompletedState()
                  : SafeArea(
                      child: Column(
                        children: [
                          const SizedBox(height: 6),
                          Expanded(
                            child: CardSwiper(
                              controller: _controller,
                              cardsCount: matches.length,
                              isLoop: true,
                              numberOfCardsDisplayed: matches.length > 2
                                  ? 3
                                  : matches.length,
                              backCardOffset: const Offset(0, 14),
                              scale: 0.94,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              allowedSwipeDirection:
                                  const AllowedSwipeDirection.symmetric(
                                    horizontal: true,
                                  ),
                              cardBuilder:
                                  (context, index, percentX, percentY) {
                                    return MatchDiscoveryCard(
                                      match: matches[index],
                                      onTap: () {
                                        Navigator.pushNamed(
                                          context,
                                          AppRoutes.peerProfile,
                                          arguments: matches[index].id,
                                        );
                                      },
                                    );
                                  },
                              onSwipe:
                                  (previousIndex, currentIndex, direction) {
                                    if (!PaywallGateHelper.checkPro(
                                      context,
                                      message:
                                          'Upgrade to Pro to match with peers.',
                                    )) {
                                      return false;
                                    }
                                    final match = matches[previousIndex];
                                    if (direction ==
                                        CardSwiperDirection.right) {
                                      context.read<MatchesBloc>().add(
                                        MatchConnectRequested(match.id),
                                      );
                                      AppSnackBar.showSuccess(
                                        context,
                                        'Connected with ${match.displayName}',
                                      );
                                    } else if (direction ==
                                        CardSwiperDirection.left) {
                                      context.read<MatchesBloc>().add(
                                        MatchPassRequested(match.id),
                                      );
                                    }
                                    return true;
                                  },
                              onEnd: () {
                                setState(() => _isFinished = true);
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          _SwipeDirectionGuide(),
                          SizedBox(
                            height: widget.hasHomeBottomNav
                                ? kBottomNavigationBarHeight + kToolbarHeight + 1
                                : 16,
                          ),
                        ],
                      ),
                    );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColor.badgeBlueBg,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 40,
              color: AppColor.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'You are all caught up!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColor.lightTextPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Check back later for new curated peer recommendations.',
            style: TextStyle(fontSize: 13, color: AppColor.lightTextSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              setState(() => _isFinished = false);
              context.read<MatchesBloc>().add(const MatchesFetchRequested());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColor.primaryBlue,
              foregroundColor: AppColor.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Refresh Matches'),
          ),
        ],
      ),
    );
  }
}

class _SwipeDirectionGuide extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppColor.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.lightBorder.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: _SwipeDirectionLabel(
              icon: Icons.swipe_left_rounded,
              direction: 'Swipe left',
              action: 'Pass',
              color: AppColor.primaryPink,
            ),
          ),
          Container(
            width: 1,
            height: 30,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColor.lightBorder,
          ),
          const Expanded(
            child: _SwipeDirectionLabel(
              icon: Icons.swipe_right_rounded,
              direction: 'Swipe right',
              action: 'Connect',
              color: AppColor.primaryBlue,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeDirectionLabel extends StatelessWidget {
  final IconData icon;
  final String direction;
  final String action;
  final Color color;

  const _SwipeDirectionLabel({
    required this.icon,
    required this.direction,
    required this.action,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 21),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                direction,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColor.lightTextSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                action,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
