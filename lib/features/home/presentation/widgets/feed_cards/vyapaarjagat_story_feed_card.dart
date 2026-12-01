import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 3 - Widget 14: VyapaarJagat Story (`L2 Story Spotlight`)
/// Highlights editorial and business case studies from VyapaarJagat to inspire and educate members.
class VyapaarJagatStoryFeedCard extends StatelessWidget {
  final String storyId;
  final String headline;
  final String summary;
  final String? coverImageUrl;
  final String readTime;
  final String category;
  final VoidCallback? onReadStory;

  const VyapaarJagatStoryFeedCard({
    super.key,
    this.storyId = 'vj_01',
    this.headline =
        'How Kirit Patel Scaled Organic Spices from a Home Kitchen to ₹18 Cr Annual Revenue',
    this.summary =
        'Through cross-city distributor connections established on PeersGlobal, Kirit expanded from local markets into 14 major supermarket chains across 6 states.',
    this.coverImageUrl =
        'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?auto=format&fit=crop&w=800&q=80',
    this.readTime = '3 min read',
    this.category = 'MSME SUCCESS STORY',
    this.onReadStory,
  });

  void _shareStory() {
    final text =
        'Inspiring MSME Story: "$headline"\n'
        'Read this VyapaarJagat feature on the PeersGlobal Unity App!';
    SharePlus.instance.share(ShareParams(text: text));
  }

  @override
  Widget build(BuildContext context) {
    final resolvedCover = coverImageUrl != null
        ? MediaUrlUtils.resolve(coverImageUrl!)
        : null;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cover Image with Scrim and Badges
          Stack(
            children: [
              SizedBox(
                height: 180,
                width: double.infinity,
                child: resolvedCover != null
                    ? CachedNetworkImage(
                        imageUrl: resolvedCover,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            Container(color: TimelineCardTheme.feedMist),
                        placeholder: (context, url) =>
                            Container(color: TimelineCardTheme.feedMist),
                      )
                    : Container(color: TimelineCardTheme.feedMist),
              ),
              // Dark Gradient Scrim for text readability
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.1),
                        Colors.black.withOpacity(0.7),
                      ],
                    ),
                  ),
                ),
              ),
              // Top Badges
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: TimelineCardTheme.gold,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: TimelineCardTheme.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _shareStory,
                      icon: const Icon(
                        Icons.share_outlined,
                        size: 20,
                        color: Colors.white,
                      ),
                      tooltip: 'Share Story',
                    ),
                  ],
                ),
              ),
              // Bottom Cover Meta: Source + Read Time
              Positioned(
                bottom: 12,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_stories_rounded,
                      size: 14,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'VyapaarJagat Feature',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      readTime,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Headline
                Text(
                  headline,
                  style: TimelineCardTheme.titleLarge.copyWith(
                    fontSize: 16,
                    height: 1.35,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Excerpt
                Text(
                  summary,
                  style: TimelineCardTheme.bodyRegular.copyWith(
                    fontSize: 13,
                    color: TimelineCardTheme.textSecondary,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),

                // Primary CTA Button
                SizedBox(
                  width: double.infinity,
                  height: TimelineCardTheme.buttonHeight,
                  child: ElevatedButton.icon(
                    onPressed:
                        onReadStory ??
                        () => Navigator.pushNamed(
                          context,
                          AppRoutes.vyapaarJagatStory,
                        ),
                    icon: const Icon(
                      Icons.menu_book_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Read Full Case Study',
                      style: TimelineCardTheme.buttonText,
                    ),
                    style: TimelineCardTheme.primaryButtonStyle.copyWith(
                      backgroundColor: WidgetStateProperty.all(
                        TimelineCardTheme.actionBlue,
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
