import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_bloc.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_event.dart';
import 'package:unity/features/leaderboard/presentation/bloc/leaderboard_state.dart';
import 'package:unity/features/leaderboard/presentation/widgets/leaderboard_list_item.dart';
import 'package:unity/features/leaderboard/presentation/widgets/top_three_podium.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/auth_storage.dart';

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
      backgroundColor: AppColor.backgroundSecondary,
      appBar: AppBar(
        title: Text(
          'Leaderboard',
          style: AppTypography.appBarTitle,
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: AppColor.textPrimary),
      ),
      body: BlocBuilder<LeaderboardBloc, LeaderboardState>(
          builder: (context, state) {
            if (state is LeaderboardLoading) {
              return const Center(child: CircularProgressIndicator(color: AppColor.primary));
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
                        context.read<LeaderboardBloc>().add(FetchCoinLeaderboard());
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
                  slivers: [
                    const SliverToBoxAdapter(child: SizedBox(height: kToolbarHeight + 20)),
                    // Podium section
                    SliverToBoxAdapter(
                      child: TopThreePodium(
                        topThree: topThree,
                        currentUserId: _currentUserId,
                      ),
                    ),
                    // List section
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 10, bottom: 40),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            return LeaderboardListItem(member: others[index]);
                          },
                          childCount: others.length,
                        ),
                      ),
                    ),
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
