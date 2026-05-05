import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_event.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_state.dart';
import 'package:unity/features/leaderboard/presentation/widgets/leaderboard_list_item.dart';
import 'package:unity/features/leaderboard/presentation/widgets/top_three_podium.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/leaderboard/presentation/screens/coin_history_screen.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/leaderboard/presentation/screens/how_to_earn_coins_screen.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  String? _currentUserId;
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
    context.read<LeaderboardBloc>().add(FetchCoinLeaderboard());
  }

  Future<void> _loadCurrentUserId() async {
    final id = await _authStorage.getUserId();
    if (mounted) {
      setState(() {
        _currentUserId = id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocBuilder<LeaderboardBloc, LeaderboardState>(
        builder: (context, state) {
          if (state is LeaderboardLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColor.primary),
            );
          } else if (state is LeaderboardError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Error: ${state.message}',
                    style: const TextStyle(color: AppColor.error),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<LeaderboardBloc>().add(
                        FetchCoinLeaderboard(),
                      );
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          } else if (state is LeaderboardLoaded) {
            final topThree = state.members.take(3).toList();
            final others = state.members.skip(3).toList();

            return RefreshIndicator(
              onRefresh: () async {
                context.read<LeaderboardBloc>().add(FetchCoinLeaderboard());
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Sticky Collapsing Header
                  SliverAppBar(
                    expandedHeight: 400, // Increased to fit the title and podium
                    pinned: true,
                    backgroundColor: const Color(0xFF0047AB),
                    elevation: 8,
                    shadowColor: Colors.black.withOpacity(0.2),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(32),
                      ),
                    ),
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    actions: [
                      IconButton(
                        icon: const Icon(Iconsax.timer_1, color: Colors.white),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CoinsScreen(),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(
                          Iconsax.message_question,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HowToEarnCoinsScreen(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      centerTitle: true,
                      title: LayoutBuilder(
                        builder: (context, constraints) {
                          final double percentage =
                              (constraints.maxHeight - kToolbarHeight) /
                              (380 - kToolbarHeight);
                          final bool isCollapsed = percentage < 0.2;

                          return isCollapsed
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'TOP 3',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Mini avatars for top 3
                                    Row(
                                      children: topThree
                                          .map(
                                            (m) => Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 2,
                                                  ),
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 1,
                                                  ),
                                                ),
                                                child: CircleAvatar(
                                                  radius: 12,
                                                  backgroundImage:
                                                      m.profilePhotoUrl != null
                                                      ? NetworkImage(
                                                          m.profilePhotoUrl!,
                                                        )
                                                      : null,
                                                  backgroundColor:
                                                      Colors.white24,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ],
                                ).animate().fadeIn(duration: 300.ms)
                              : const SizedBox.shrink();
                        },
                      ),
                      background: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(32),
                        ),
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF001F3F),
                                Color(0xFF0047AB),
                                Color(0xFF0074D9),
                              ],
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 90, bottom: 10),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'TOP COMMUNITY BUILDERS',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 4,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TopThreePodium(
                                  topThree: topThree,
                                  currentUserId: _currentUserId,
                                )
                                    .animate()
                                    .fadeIn(duration: 800.ms)
                                    .scale(
                                      begin: const Offset(0.8, 0.8),
                                      duration: 800.ms,
                                      curve: Curves.easeOutBack,
                                    )
                                    .slideY(
                                      begin: 0.2,
                                      end: 0,
                                      duration: 800.ms,
                                    ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // List Section Background "Sheet"
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'COMMUNITY BUILDERS',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppColor.textHeading,
                                  letterSpacing: 1.5,
                                  fontSize: 18,
                                ),
                              ),
                              Container(
                                height: 3,
                                width: 40,
                                decoration: BoxDecoration(
                                  color: AppColor.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.primary.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${state.members.length} Total',
                              style: AppTypography.caption.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColor.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // List section
                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      return LeaderboardListItem(member: others[index])
                          .animate(delay: (index * 80).ms)
                          .fadeIn(duration: 500.ms)
                          .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad)
                          .scale(
                            begin: const Offset(0.95, 0.95),
                            end: const Offset(1, 1),
                          );
                    }, childCount: others.length),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
