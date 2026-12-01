import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

class TournamentCircleEntry {
  final int rank;
  final String name;
  final int points;
  final String city;

  const TournamentCircleEntry({
    required this.rank,
    required this.name,
    required this.points,
    required this.city,
  });
}

/// Wave 3 - Widget 15: Circle vs Circle Impact Tournament (`L6 Leaderboard`)
/// Gamifies chapter engagement with real-time rankings, point differentials, and point contribution calls.
class ImpactTournamentFeedCard extends StatelessWidget {
  final String tournamentName;
  final String timeLeft;
  final List<TournamentCircleEntry> topCircles;
  final TournamentCircleEntry userCircle;
  final VoidCallback? onContributePoints;
  final VoidCallback? onViewFullLeaderboard;

  const ImpactTournamentFeedCard({
    super.key,
    this.tournamentName = 'Q4 Regional Impact League',
    this.timeLeft = 'Ends in 4 days',
    this.topCircles = const [
      TournamentCircleEntry(rank: 1, name: 'Surat Diamond Circle', points: 1840, city: 'Surat'),
      TournamentCircleEntry(rank: 2, name: 'Ahmedabad Apex Circle', points: 1620, city: 'Ahmedabad'),
      TournamentCircleEntry(rank: 3, name: 'Vadodara Innovators', points: 1390, city: 'Vadodara'),
    ],
    this.userCircle = const TournamentCircleEntry(
      rank: 4,
      name: 'Pune Leaders Circle',
      points: 1180,
      city: 'Pune',
    ),
    this.onContributePoints,
    this.onViewFullLeaderboard,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.gold.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    size: 18,
                    color: TimelineCardTheme.gold,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CHAPTER TOURNAMENT',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      Text(
                        tournamentName,
                        style: TimelineCardTheme.titleMedium.copyWith(fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    timeLeft,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: TimelineCardTheme.alertRed,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Top 3 Podium List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: topCircles.map((circle) {
                final isFirst = circle.rank == 1;
                final isSecond = circle.rank == 2;
                final isThird = circle.rank == 3;

                Color trophyColor = TimelineCardTheme.gold;
                if (isSecond) trophyColor = const Color(0xFFA0AAB8);
                if (isThird) trophyColor = const Color(0xFFC8824A);

                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: isFirst
                        ? TimelineCardTheme.gold.withOpacity(0.08)
                        : TimelineCardTheme.feedMist.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isFirst
                          ? TimelineCardTheme.gold.withOpacity(0.4)
                          : TimelineCardTheme.feedMist,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded, size: 20, color: trophyColor),
                      const SizedBox(width: 8),
                      Text(
                        '#${circle.rank}',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isFirst ? TimelineCardTheme.navy : TimelineCardTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${circle.name} (${circle.city})',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: isFirst ? FontWeight.w700 : FontWeight.w600,
                            color: TimelineCardTheme.navy,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${circle.points} pts',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isFirst ? TimelineCardTheme.actionBlue : TimelineCardTheme.navy,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // User Circle Status Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: TimelineCardTheme.actionBlue.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: TimelineCardTheme.actionBlue.withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, size: 20, color: TimelineCardTheme.actionBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Chapter: ${userCircle.name}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: TimelineCardTheme.navy,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Rank #${userCircle.rank} · ${userCircle.points} pts (210 pts to Bronze)',
                          style: TimelineCardTheme.captionStyle.copyWith(fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Primary CTA Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: TimelineCardTheme.buttonHeight,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (onContributePoints != null) {
                    onContributePoints!();
                  } else {
                    Navigator.pushNamed(context, AppRoutes.postAsk);
                  }
                },
                icon: const Icon(Icons.bolt_rounded, size: 18, color: Colors.white),
                label: const Text(
                  'Contribute Chapter Points',
                  style: TimelineCardTheme.buttonText,
                ),
                style: TimelineCardTheme.primaryButtonStyle.copyWith(
                  backgroundColor: WidgetStateProperty.all(TimelineCardTheme.actionBlue),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Full leaderboard link
          Center(
            child: TextButton(
              onPressed: onViewFullLeaderboard,
              child: const Text(
                'View Full Regional Leaderboard',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: TimelineCardTheme.actionBlue,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
