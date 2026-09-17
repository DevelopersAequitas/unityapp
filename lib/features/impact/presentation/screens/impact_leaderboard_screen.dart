import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_bloc.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_event.dart';
import 'package:unity/features/impact/presentation/bloc/impact_leaderboard_state.dart';
import 'package:unity/features/impact/presentation/screens/how_to_earn_impact_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:intl/intl.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/widgets/peer_details_leaderboard_tile.dart';
import 'package:unity/widgets/sticky_user_leaderboard_tile.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class ImpactLeaderboardScreen extends StatefulWidget {
  const ImpactLeaderboardScreen({super.key});

  @override
  State<ImpactLeaderboardScreen> createState() =>
      _ImpactLeaderboardScreenState();
}

class _ImpactLeaderboardScreenState extends State<ImpactLeaderboardScreen> {
  String? _currentUserId;
  Map<String, dynamic>? _currentUserProfile;
  final AuthStorage _authStorage = AuthStorage();

  @override
  void initState() {
    super.initState();
    _loadCurrentUserId();
    context.read<ImpactLeaderboardBloc>().add(FetchImpactLeaderboard());
  }

  Future<void> _loadCurrentUserId() async {
    final id = await MembersCacheService.instance.getCurrentUserId() ??
        await _authStorage.getUserId();
    final profile = await MembersCacheService.instance.getCurrentUserProfile(forceRefresh: true);
    if (mounted) {
      setState(() {
        _currentUserId = id?.toString().trim();
        _currentUserProfile = profile;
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

  int _getExactInt(dynamic obj, List<String> keys) {
    if (obj == null) return 0;
    if (obj is Map) {
      final userMap = obj['user'] is Map ? obj['user'] as Map : null;
      for (final k in keys) {
        final raw = obj[k] ?? userMap?[k];
        if (raw != null) {
          final parsed = int.tryParse(raw.toString());
          if (parsed != null) return parsed;
        }
      }
      return 0;
    }
    try {
      return (obj as dynamic).lifeImpactedCount ?? 0;
    } catch (_) {}
    return 0;
  }

  String? _getExactProp(dynamic obj, List<String> keys) {
    if (obj == null) return null;
    if (obj is Map) {
      final userMap = obj['user'] is Map ? obj['user'] as Map : null;
      for (final k in keys) {
        final val = obj[k] ?? userMap?[k];
        if (val != null && val.toString().trim().isNotEmpty) {
          return val.toString().trim();
        }
      }
    } else {
      try {
        final r = (obj as dynamic).rank ?? (obj as dynamic).medalRank;
        if (r != null && r.toString().trim().isNotEmpty) return r.toString().trim();
      } catch (_) {}
    }
    return null;
  }

  Widget? _buildStickyUserTile(List<ImpactMember> members) {
    if (_currentUserId == null || _currentUserId!.trim().isEmpty) return null;

    final normalizedCurrentId = _currentUserId!.trim().toLowerCase();
    ImpactMember? userMember;
    int? userRank;
    for (int i = 0; i < members.length; i++) {
      final mId = members[i].id.toString().trim().toLowerCase();
      if (mId == normalizedCurrentId) {
        userMember = members[i];
        userRank = members[i].rank > 0 ? members[i].rank : i + 1;
        break;
      }
    }

    // If user is already in top 20, no need to show sticky bottom bar
    if (userRank != null && userRank <= 20) {
      return null;
    }

    final dynamic tileMember = userMember ?? _currentUserProfile;
    if (tileMember == null) return null;

    final String rankText = userRank != null
        ? '$userRank'
        : (_getExactProp(_currentUserProfile, [
              'rank',
              'my_rank',
              'user_rank',
              'impact_rank',
              'leaderboard_rank',
              'position',
            ]) ??
            '21');

    final cleanRankStr = rankText.replaceAll(RegExp(r'[^0-9]'), '');
    final int? parsedRank = int.tryParse(cleanRankStr);
    if (parsedRank != null && parsedRank > 0 && parsedRank <= 20) {
      return null;
    }

    final int impactCount = userMember != null
        ? userMember.lifeImpactedCount
        : _getExactInt(_currentUserProfile, [
            'life_impacted_count',
            'total_life_impact',
            'life_impacted',
            'life_impact',
          ]);

    return StickyUserLeaderboardTile(
      member: tileMember,
      rankText: rankText,
      onTap: () => _navigateToProfile(_currentUserId!),
      action: Text(
        "${NumberFormat.decimalPattern().format(impactCount)} Impact",
        style: const TextStyle(
          color: Color(0xFF4A56A7),
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Shared background gradient from Home/Coin Leaderboard
    const Color bgStart = Color(0xFFF3F5FF);
    const Color bgEnd = Colors.white;

    return Scaffold(
      backgroundColor: bgEnd,
      appBar: AppBar(
        backgroundColor: bgStart,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Impact Leaderboard",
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
                    builder: (context) => const HowToEarnImpactScreen(),
                  ),
                );
              },
              icon: Icon(Icons.person, color: AppColor.primary, size: 18),
              label: const Text(
                "Impact Rules",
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
      bottomNavigationBar:
          BlocBuilder<ImpactLeaderboardBloc, ImpactLeaderboardState>(
        builder: (context, state) {
          if (state is ImpactLeaderboardLoaded) {
            return _buildStickyUserTile(state.members) ??
                const SizedBox.shrink();
          }
          return const SizedBox.shrink();
        },
      ),
      body: BlocBuilder<ImpactLeaderboardBloc, ImpactLeaderboardState>(
        builder: (context, state) {
          if (state is ImpactLeaderboardLoading) {
            return Center(
              child: CircularProgressIndicator(color: AppColor.primary),
            );
          } else if (state is ImpactLeaderboardError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Error: ${state.message}',
                    style: TextStyle(color: AppColor.error),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<ImpactLeaderboardBloc>().add(
                      FetchImpactLeaderboard(),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          } else if (state is ImpactLeaderboardLoaded) {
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
                onRefresh: () async => context
                    .read<ImpactLeaderboardBloc>()
                    .add(FetchImpactLeaderboard()),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: ImpactPodiumWidget(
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
                              action: Text(
                                "${NumberFormat.decimalPattern().format(user.lifeImpactedCount)} Impact",
                                style: const TextStyle(
                                  color: Color(0xFF4A56A7),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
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

class ImpactPodiumWidget extends StatelessWidget {
  final List<dynamic> topThree;
  final Function(String) onUserTap;
  const ImpactPodiumWidget({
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
          UserStatusAvatar(
            userId: (user.id ?? '').toString(),
            avatarUrl: user.profilePhotoUrl ?? '',
            userName: user.displayName ?? '',
            size: isFirst ? 90 : 76,
            showRank: false,
            showOnlineStatus: true,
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
          Text(
            "${NumberFormat.decimalPattern().format(user.lifeImpactedCount)} Impact",
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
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
