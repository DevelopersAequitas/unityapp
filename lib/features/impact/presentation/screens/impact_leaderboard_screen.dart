import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_event.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_state.dart';
import 'package:unity/features/impact/presentation/widgets/impact_leaderboard_list_item.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/impact/presentation/screens/impact_history_screen.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/impact/presentation/screens/how_to_earn_impact_screen.dart';

class ImpactLeaderboardScreen extends StatefulWidget {
  const ImpactLeaderboardScreen({super.key});

  @override
  State<ImpactLeaderboardScreen> createState() =>
      _ImpactLeaderboardScreenState();
}

class _ImpactLeaderboardScreenState extends State<ImpactLeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ImpactLeaderboardBloc>().add(FetchImpactLeaderboard());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocBuilder<ImpactLeaderboardBloc, ImpactLeaderboardState>(
        builder: (context, state) {
          if (state is ImpactLeaderboardLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColor.primary),
            );
          } else if (state is ImpactLeaderboardError) {
            return Center(child: Text('Error: ${state.message}'));
          } else if (state is ImpactLeaderboardLoaded) {
            final topThree = state.members.take(3).toList();
            final others = state.members.skip(3).toList();

            return RefreshIndicator(
              onRefresh: () async {
                context.read<ImpactLeaderboardBloc>().add(
                  FetchImpactLeaderboard(),
                );
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // Professional Corporate Header (Unified Brand Blue)
                  SliverAppBar(
                    expandedHeight: 340,
                    pinned: true,
                    backgroundColor: const Color(0xFF0047AB), // Primary Blue
                    elevation: 8,
                    shadowColor: Colors.black.withValues(alpha: 0.2),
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
                        icon: const Icon(Iconsax.clock, color: Colors.white),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ImpactHistoryScreen(),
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
                              builder: (context) => const HowToEarnImpactScreen(),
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
                              (340 - kToolbarHeight);
                          final bool isCollapsed = percentage < 0.2;
                          return isCollapsed
                              ? const Text(
                                  'Lives Impacted',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ).animate().fadeIn()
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
                                Color(0xFF001F3F), // Deep Navy
                                Color(0xFF0047AB), // Royal Blue
                                Color(0xFF0074D9), // Bright Blue
                              ],
                            ),
                          ),
                          child:
                              Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(height: 40),
                                      const Text(
                                        'TOP IMPACT LEADERS',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                          letterSpacing: 4,
                                        ),
                                      ),
                                      const SizedBox(height: 24),
                                      // Professional Top 3 Display
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          if (topThree.length > 1)
                                            _TopLeaderCard(
                                              member: topThree[1],
                                              rank: 2,
                                            ),
                                          if (topThree.isNotEmpty)
                                            _TopLeaderCard(
                                              member: topThree[0],
                                              rank: 1,
                                              isMajor: true,
                                            ),
                                          if (topThree.length > 2)
                                            _TopLeaderCard(
                                              member: topThree[2],
                                              rank: 3,
                                            ),
                                        ],
                                      ),
                                    ],
                                  )
                                  .animate()
                                  .fadeIn(duration: 600.ms)
                                  .slideY(begin: 0.1, end: 0),
                        ),
                      ),
                    ),
                  ),

                  // Ranking List
                  SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(40),
                          topRight: Radius.circular(40),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                ' IMPACT CREATORS',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: AppColor.textHeading,
                                  fontSize: 16,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${state.members.length} Members',
                                style: AppTypography.caption.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 4,
                            width: 40,
                            decoration: BoxDecoration(
                              color: AppColor.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      return ImpactLeaderboardListItem(member: others[index])
                          .animate(delay: (index * 50).ms)
                          .fadeIn(duration: 400.ms)
                          .slideY(
                            begin: 0.2,
                            end: 0,
                            curve: Curves.easeOutQuad,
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

class _TopLeaderCard extends StatelessWidget {
  final dynamic member;
  final int rank;
  final bool isMajor;

  const _TopLeaderCard({
    required this.member,
    required this.rank,
    this.isMajor = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = isMajor ? 100.0 : 75.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size + 8,
                height: size + 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isMajor ? const Color(0xFFFFD700) : Colors.white24,
                    width: isMajor ? 3 : 1,
                  ),
                ),
              ),
              CircleAvatar(
                radius: size / 2,
                backgroundImage: member.profilePhotoUrl != null
                    ? NetworkImage(member.profilePhotoUrl!)
                    : null,
                backgroundColor: Colors.white12,
                child: member.profilePhotoUrl == null
                    ? Text(
                        member.displayName[0],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isMajor ? const Color(0xFFFFD700) : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#$rank',
                    style: TextStyle(
                      color: isMajor ? Colors.black : Colors.teal[900],
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 90,
            child: Text(
              member.displayName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${NumberFormat.decimalPattern('en_us').format(member.lifeImpactedCount)} IMPACT',
            style: TextStyle(
              color: isMajor ? const Color(0xFFFFD700) : Colors.white70,
              fontWeight: FontWeight.w900,
              fontSize: 10,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
