import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/features/impact/presentation/screens/impact_leaderboard_screen.dart';
import 'package:unity/features/leaderboard/presentation/screens/leaderboard_screen.dart';
import 'package:unity/features/intro_videos/presentation/screens/intro_videos_screen.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

class HomeStatsCards extends StatefulWidget {
  final int livesImpacted;
  final int coins;

  const HomeStatsCards({
    super.key,
    required this.livesImpacted,
    required this.coins,
  });

  @override
  State<HomeStatsCards> createState() => _HomeStatsCardsState();
}

class _HomeStatsCardsState extends State<HomeStatsCards> {
  int _videoCount = 0;
  bool _isLoadingCount = true;

  @override
  void initState() {
    super.initState();
    _fetchVideoCount();
  }

  Future<void> _fetchVideoCount() async {
    try {
      final response = await ApiService().get(ApiEndpoints.introVideos, requiresAuth: true);
      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(response.body);
        final List<dynamic> dataList = jsonResponse['data'] ?? [];
        final filteredCount = dataList.where((item) =>
            item['intro_video_url'] != null &&
            item['intro_video_url'].toString().trim().isNotEmpty).length;
        if (mounted) {
          setState(() {
            _videoCount = filteredCount;
            _isLoadingCount = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingCount = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayValue = _isLoadingCount
        ? '...'
        : NumberFormat.decimalPattern('en_us').format(_videoCount);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              context,
              title: 'Lives Impacted',
              value: NumberFormat.decimalPattern('en_us').format(widget.livesImpacted),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ImpactLeaderboardScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              context,
              title: 'Coins Earned',
              value: NumberFormat.decimalPattern('en_us').format(widget.coins),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const LeaderboardScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              context,
              title: 'Intro Videos',
              value: displayValue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const IntroVideosScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        value,
                        style: AppTypography.headingLarge.copyWith(
                          fontSize: 16,
                          color: AppColor.textHeading,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
