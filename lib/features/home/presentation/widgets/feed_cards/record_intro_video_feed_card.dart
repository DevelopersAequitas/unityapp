import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 3 - Widget 10: Record 30s Business Intro (`L5 Media Capture`)
/// Prompts the user to record a 30-second video elevator pitch for their business,
/// highlighting profile visibility boosts and key speaking points.
class RecordIntroVideoFeedCard extends StatelessWidget {
  final VoidCallback? onRecordTap;
  final VoidCallback? onWatchExamplesTap;

  const RecordIntroVideoFeedCard({
    super.key,
    this.onRecordTap,
    this.onWatchExamplesTap,
  });

  void _handleRecord(BuildContext context) {
    if (onRecordTap != null) {
      onRecordTap!();
    } else {
      // Navigate to media portfolio to record/upload intro video
      Navigator.pushNamed(context, AppRoutes.editMediaPortfolio);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Accent Bar
          Container(
            height: 3.5,
            width: double.infinity,
            color: TimelineCardTheme.actionBlue,
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with Eyebrow and "4x Boost" badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: TimelineCardTheme.actionBlue.withOpacity(
                              0.08,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.videocam_rounded,
                            size: 18,
                            color: TimelineCardTheme.actionBlue,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'VIDEO SHOWCASE',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: TimelineCardTheme.actionBlue,
                          ),
                        ),
                      ],
                    ),
                    // Container(
                    //   padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    //   decoration: BoxDecoration(
                    //     color: TimelineCardTheme.gold.withOpacity(0.15),
                    //     borderRadius: BorderRadius.circular(10),
                    //   ),
                    //   child: const Row(
                    //     mainAxisSize: MainAxisSize.min,
                    //     children: [
                    //       Icon(Icons.trending_up_rounded, size: 14, color: Color(0xFFB38210)),
                    //       SizedBox(width: 4),
                    //       Text(
                    //         '4x Profile Views',
                    //         style: TextStyle(
                    //           fontFamily: 'Inter',
                    //           fontSize: 11,
                    //           fontWeight: FontWeight.w700,
                    //           color: Color(0xFFB38210),
                    //         ),
                    //       ),
                    //     ],
                    //   ),
                    // ),
                  ],
                ),
                const SizedBox(height: 12),

                // Main Title
                Text(
                  'Introduce Your Business in 30 Seconds',
                  style: TimelineCardTheme.titleLarge.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  'Peers want to hear from the founder directly. A quick intro builds immediate trust across all chapters.',
                  style: TimelineCardTheme.bodyRegular.copyWith(
                    fontSize: 13,
                    color: TimelineCardTheme.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),

                // 3 Speaking Points Box
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.feedMist.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: TimelineCardTheme.feedMist),
                  ),
                  child: Column(
                    children: [
                      _buildPromptRow('1', 'Your name & company identity'),
                      const SizedBox(height: 6),
                      _buildPromptRow(
                        '2',
                        'Primary product or service offering',
                      ),
                      const SizedBox(height: 6),
                      _buildPromptRow('3', 'Your ideal client or referral ask'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Primary CTA Button
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed: () => _handleRecord(context),
                    icon: const Icon(
                      Icons.videocam_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Record Intro (30s)',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: TimelineCardTheme.primaryButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(
                        TimelineCardTheme.actionBlue,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),

                // Secondary CTA
                Center(
                  child: TextButton(
                    onPressed:
                        onWatchExamplesTap ??
                    () => Navigator.pushNamed(context, AppRoutes.shorts),
                    child: const Text(
                      'Watch Peer Intros',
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

  Widget _buildPromptRow(String stepNumber, String text) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: TimelineCardTheme.actionBlue,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            stepNumber,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: TimelineCardTheme.navy,
            ),
          ),
        ),
      ],
    );
  }
}
