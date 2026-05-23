import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_event.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_state.dart';
import 'package:unity/features/leaderboard/presentation/screens/how_to_earn_coins_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/widgets/peer_details_leaderboard_tile.dart';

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

  void _navigateToProfile(String userId) {
    if (userId == _currentUserId) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProfileScreen()),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MemberProfileScreen(memberId: userId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color bgStart = Color(0xFFF3F5FF);
    const Color bgEnd = Colors.white;

    return Scaffold(
      backgroundColor: bgEnd,
      appBar: SharedAppBar(
        backgroundColor: bgStart,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Leaderboard",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const HowToEarnCoinsScreen(),
                  ),
                );
              },
              icon: Image.asset('assets/coin.png', width: 18, height: 18),
              label: const Text(
                "Coin Rules",
                style: TextStyle(
                  color: Color(0xFF4A56A7),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF4A56A7), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
            ),
          ),
        ],
      ),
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
                    onPressed: () => context.read<LeaderboardBloc>().add(
                      FetchCoinLeaderboard(),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          } else if (state is LeaderboardLoaded) {
            final members = state.members;
            final topThree = [
              members.length > 1 ? members[1] : null, // 2nd
              members.isNotEmpty ? members[0] : null, // 1st
              members.length > 2 ? members[2] : null, // 3rd
            ];
            final listData = members.skip(3).toList();

            return Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [bgStart, bgEnd],
                ),
              ),
              child: RefreshIndicator(
                onRefresh: () async =>
                    context.read<LeaderboardBloc>().add(FetchCoinLeaderboard()),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: PodiumWidget(
                        topThree: topThree,
                        onUserTap: _navigateToProfile,
                      ),
                    ),
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final user = listData[index];
                        return Column(
                          children: [
                            PeerDetailsLeaderboardTile(
                              member: user,
                              rank: index + 4,
                              onTap: () => _navigateToProfile(user.id),
                              action: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/coin.png',
                                    width: 20,
                                    height: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    NumberFormat.decimalPattern().format(
                                      user.coinsBalance,
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF4A56A7),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (index < listData.length - 1)
                              const Divider(
                                height: 1,
                                color: Color(0xFFF1F1F1),
                              ),
                          ],
                        );
                      }, childCount: listData.length),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  ],
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class PodiumWidget extends StatelessWidget {
  final List<dynamic> topThree;
  final Function(String) onUserTap;
  const PodiumWidget({
    super.key,
    required this.topThree,
    required this.onUserTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topThree[0] != null)
            _buildPodiumColumn(
              topThree[0],
              100,
              const Color(0xFFFDD835),
            ), // 2nd
          const SizedBox(width: 4),
          if (topThree[1] != null)
            _buildPodiumColumn(
              topThree[1],
              140,
              const Color(0xFFFFEB3B),
              isFirst: true,
            ), // 1st
          const SizedBox(width: 4),
          if (topThree[2] != null)
            _buildPodiumColumn(topThree[2], 85, const Color(0xFFFFD600)), // 3rd
        ],
      ),
    );
  }

  Widget _buildPodiumColumn(
    dynamic user,
    double height,
    Color blockColor, {
    bool isFirst = false,
  }) {
    return GestureDetector(
      onTap: () => onUserTap(user.id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: isFirst ? 45 : 38,
            backgroundColor: Colors.grey[300],
            backgroundImage: user.profilePhotoUrl != null
                ? NetworkImage(user.profilePhotoUrl!)
                : null,
            child: user.profilePhotoUrl == null
                ? Text(
                    user.displayName[0],
                    style: TextStyle(fontSize: isFirst ? 30 : 24),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: isFirst ? 100 : 80,
            child: Text(
              user.displayName.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/coin.png', width: 18, height: 18),
              const SizedBox(width: 2),
              Text(
                NumberFormat.decimalPattern().format(user.coinsBalance),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: 105,
            height: height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [blockColor, blockColor.withValues(alpha: 0.8)],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Center(
              child: Text(
                "${user.rank}",
                style: TextStyle(
                  fontSize: isFirst ? 60 : 45,
                  fontWeight: FontWeight.w900,
                  color: Colors.black.withValues(alpha: 0.15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
