import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 2 - Widget 08: Your Next Impact Title (`L6 Progress Ring`)
/// Visualizes the user's progress towards their next community title (e.g., Gold -> Diamond Peer)
/// using a gold circular progress ring, breakdown chips, and clear next steps.
class NextImpactTitleFeedCard extends StatelessWidget {
  final String currentTitle;
  final String nextTitle;
  final int completedActs;
  final int totalActsRequired;
  final List<String> pendingRequirements;
  final String nextPerkSummary;
  final VoidCallback? onActTap;
  final VoidCallback? onRulesTap;

  const NextImpactTitleFeedCard({
    super.key,
    this.currentTitle = 'Gold Peer',
    this.nextTitle = 'Diamond Peer',
    this.completedActs = 7,
    this.totalActsRequired = 10,
    this.pendingRequirements = const [
      '2 Referrals given to circle peers',
      '1 Client testimonial received',
    ],
    this.nextPerkSummary = 'Unlocks National Multi-City Spotlight and verified Diamond badge.',
    this.onActTap,
    this.onRulesTap,
  });

  double get _progress => totalActsRequired > 0
      ? (completedActs / totalActsRequired).clamp(0.0, 1.0)
      : 0.0;

  int get _percent => (_progress * 100).round();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Gold Accent Bar
          Container(
            height: 3.5,
            width: double.infinity,
            color: TimelineCardTheme.gold,
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Eyebrow & Subtitle
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.gold.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.military_tech_rounded,
                        size: 18,
                        color: TimelineCardTheme.gold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'YOUR IMPACT JOURNEY',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: TimelineCardTheme.gold,
                          ),
                        ),
                        Text(
                          'Step up to $nextTitle',
                          style: TimelineCardTheme.titleMedium.copyWith(fontSize: 15),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.navy,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Current: $currentTitle',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Center Progress Section: Ring + Metrics
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: TimelineCardTheme.feedMist),
                  ),
                  child: Row(
                    children: [
                      // Circular Progress Ring
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 76,
                              height: 76,
                              child: CircularProgressIndicator(
                                value: _progress,
                                strokeWidth: 7,
                                backgroundColor: TimelineCardTheme.feedMist,
                                valueColor: const AlwaysStoppedAnimation<Color>(TimelineCardTheme.gold),
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$_percent%',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: TimelineCardTheme.navy,
                                  ),
                                ),
                                Text(
                                  '$completedActs/$totalActsRequired acts',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: TimelineCardTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Next Goal & Breakdown
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${totalActsRequired - completedActs} more acts to reach $nextTitle',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: TimelineCardTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...pendingRequirements.map((req) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2, right: 6),
                                        child: Icon(
                                          Icons.radio_button_unchecked_rounded,
                                          size: 13,
                                          color: TimelineCardTheme.gold,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          req,
                                          style: TimelineCardTheme.captionStyle.copyWith(
                                            fontSize: 11.5,
                                            color: TimelineCardTheme.textPrimary.withOpacity(0.85),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Perk summary
                Row(
                  children: [
                    const Icon(
                      Icons.stars_rounded,
                      size: 16,
                      color: TimelineCardTheme.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        nextPerkSummary,
                        style: TimelineCardTheme.captionStyle.copyWith(
                          fontSize: 12,
                          color: TimelineCardTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Primary CTA Button: Complete an Act
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: TimelineCardTheme.buttonHeight,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            if (onActTap != null) {
                              onActTap!();
                            } else {
                              Navigator.pushNamed(context, AppRoutes.addReferral);
                            }
                          },
                          icon: const Icon(Icons.share_rounded, size: 15, color: Colors.white),
                          label: const Text(
                            'Give Referral',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: TimelineCardTheme.primaryButtonStyle.copyWith(
                            backgroundColor: WidgetStateProperty.all(TimelineCardTheme.navy),
                            padding: WidgetStateProperty.all(
                              const EdgeInsets.symmetric(horizontal: 8),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: TimelineCardTheme.buttonHeight,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              Navigator.pushNamed(context, AppRoutes.addTestimonial),
                          icon: const Icon(Icons.rate_review_outlined,
                              size: 15, color: TimelineCardTheme.navy),
                          label: const Text(
                            'Give Testimonial',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: TimelineCardTheme.navy,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            side: const BorderSide(
                                color: TimelineCardTheme.navy, width: 1.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Sub text link
                Center(
                  child: TextButton(
                    onPressed: () {
                      if (onRulesTap != null) {
                        onRulesTap!();
                      } else {
                        Navigator.pushNamed(context, AppRoutes.coinMilestones);
                      }
                    },
                    child: const Text(
                      'View All Title Rules & Perks',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: TimelineCardTheme.actionBlue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
