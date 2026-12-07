import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../data/models/timeline_cards_config_model.dart';
import '../../domain/entities/timeline_item_entity.dart';
import 'genie_auto_wish_bar.dart';
import 'mention_text_view.dart';
import 'post_options_bottom_sheet.dart';
import 'timeline_author_row.dart';
import 'timeline_interaction_bar.dart';
import 'timeline_media_viewer.dart';
import 'timeline_post_engagement_section.dart';
import '../utils/genie_celebration_helper.dart';

class TimelineStandardCard extends StatefulWidget {
  final TimelineItemEntity item;
  final bool autoPlay;
  final VoidCallback? onLikeTap;
  final VoidCallback? onLikesCountTap;
  final VoidCallback? onCommentTap;
  final VoidCallback? onSaveTap;
  final VoidCallback? onShareTap;
  final VoidCallback? onAuthorTap;

  const TimelineStandardCard({
    super.key,
    required this.item,
    this.autoPlay = true,
    this.onLikeTap,
    this.onLikesCountTap,
    this.onCommentTap,
    this.onSaveTap,
    this.onShareTap,
    this.onAuthorTap,
  });

  @override
  State<TimelineStandardCard> createState() => _TimelineStandardCardState();
}

class _TimelineStandardCardState extends State<TimelineStandardCard> {
  bool _showHeartAnimation = false;
  int _currentMediaIndex = 0;
  bool? _isLiked;
  int? _likesCount;
  bool? _isSaved;
  int? _savesCount;

  @override
  void didUpdateWidget(covariant TimelineStandardCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.isLikedByMe != widget.item.isLikedByMe ||
        oldWidget.item.likesCount != widget.item.likesCount) {
      _isLiked = widget.item.isLikedByMe;
      _likesCount = widget.item.likesCount;
    }
    if (oldWidget.item.id != widget.item.id ||
        oldWidget.item.isSaved != widget.item.isSaved ||
        oldWidget.item.savesCount != widget.item.savesCount) {
      _isSaved = widget.item.isSaved;
      _savesCount = widget.item.savesCount;
    }
  }

  void _handleSaveTap() {
    final currentSaved = _isSaved ?? widget.item.isSaved;
    final currentCount = _savesCount ?? widget.item.savesCount;
    setState(() {
      _isSaved = !currentSaved;
      _savesCount = (currentCount + (!currentSaved ? 1 : -1)).clamp(
        0,
        999999999,
      );
    });
    widget.onSaveTap?.call();
  }

  void _handleLikeTap() {
    final currentLiked = _isLiked ?? widget.item.isLikedByMe;
    final currentCount = _likesCount ?? widget.item.likesCount;
    setState(() {
      _isLiked = !currentLiked;
      _likesCount = (currentCount + (!currentLiked ? 1 : -1)).clamp(
        0,
        999999999,
      );
    });
    widget.onLikeTap?.call();
  }

  void _handleDoubleTapLike() {
    final currentLiked = _isLiked ?? widget.item.isLikedByMe;
    final currentCount = _likesCount ?? widget.item.likesCount;
    setState(() {
      _showHeartAnimation = true;
      if (!currentLiked) {
        _isLiked = true;
        _likesCount = currentCount + 1;
      }
    });
    if (!widget.item.isLikedByMe) {
      widget.onLikeTap?.call();
    }
  }

  Widget _buildLeadershipBanner(
    BuildContext context,
    TimelineItemEntity item,
    bool isDark,
  ) {
    final isAnnouncement = item.postType == 'leadership_winner';
    final badgeText = isAnnouncement
        ? 'New Leadership Role'
        : 'Leadership Nominee';
    final ctaText = isAnnouncement ? 'View Leadership' : 'View & Vote';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.leadershipHub),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? AppColor.primaryBlue.withValues(alpha: 0.16)
                : AppColor.primaryBlue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColor.primaryBlue.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Icon(
                isAnnouncement
                    ? Icons.workspace_premium_rounded
                    : Icons.how_to_vote_rounded,
                size: 18,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  badgeText,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColor.primaryBlue,
                  ),
                ),
              ),
              Text(
                ctaText,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColor.primaryBlue,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppColor.primaryBlue,
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _resolveCarouselAspectRatio(TimelineItemEntity item) {
    for (final m in item.media) {
      if (m.width != null &&
          m.height != null &&
          m.width! > 0 &&
          m.height! > 0) {
        return (m.width! / m.height!).clamp(0.6, 1.9).toDouble();
      }
    }
    return 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final item = widget.item;
    final hasMedia = item.media.isNotEmpty;
    final genieCelebration = GenieCelebrationHelper.detect(item);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
            width: 0.8,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: TimelineAuthorRow(
              author: item.author,
              createdAt: item.createdAt,
              onMoreTap: () => PostOptionsBottomSheet.show(context, item: item),
              onAuthorTap: widget.onAuthorTap,
            ),
          ),
          // ── Double-tap anywhere on content area to like & trigger heart burst ──
          GestureDetector(
            onDoubleTap: _handleDoubleTapLike,
            behavior: HitTestBehavior.translucent,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.contentText.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                        child: MentionTextView(
                          text: item.contentText,
                          mentions: item.mentions,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            height: 1.45,
                            color: primaryTextColor,
                          ),
                        ),
                      ),
                    ],
                    if (hasMedia) ...[
                      const SizedBox(height: 10),
                      if (item.media.length == 1)
                        TimelineMediaViewer(
                          media: item.media.first,
                          autoPlay: widget.autoPlay,
                          onDoubleTap: _handleDoubleTapLike,
                        )
                      else
                        Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            Container(
                              color: item.media.any((m) => m.isVideo)
                                  ? Colors.black
                                  : (isDark
                                        ? AppColor.darkSurfaceSubtle
                                        : AppColor.lightSurfaceSubtle),
                              width: double.infinity,
                              child: AspectRatio(
                                aspectRatio: _resolveCarouselAspectRatio(item),
                                child: PageView.builder(
                                  itemCount: item.media.length,
                                  onPageChanged: (idx) {
                                    setState(() => _currentMediaIndex = idx);
                                  },
                                  itemBuilder: (context, index) {
                                    return TimelineMediaViewer(
                                      media: item.media[index],
                                      autoPlay:
                                          widget.autoPlay &&
                                          index == _currentMediaIndex,
                                      fillParent: true,
                                      onDoubleTap: _handleDoubleTapLike,
                                    );
                                  },
                                ),
                              ),
                            ),
                            Positioned(
                              top: 10,
                              right: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_currentMediaIndex + 1}/${item.media.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(
                                  item.media.length,
                                  (i) => Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 2.5,
                                    ),
                                    width: _currentMediaIndex == i ? 7 : 5,
                                    height: _currentMediaIndex == i ? 7 : 5,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _currentMediaIndex == i
                                          ? Colors.white
                                          : Colors.white.withValues(alpha: 0.4),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ],
                ),
                if (_showHeartAnimation)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 1200),
                    curve: Curves.easeOut,
                    onEnd: () {
                      if (mounted) setState(() => _showHeartAnimation = false);
                    },
                    builder: (context, value, child) {
                      // 0.00 - 0.20: fast springy pop-in (0 -> 1.28)
                      // 0.20 - 0.35: settle bounce (1.28 -> 1.0)
                      // 0.35 - 0.80: hold steady so user clearly feels the like
                      // 0.80 - 1.00: smooth fade out + gentle shrink
                      final double scale;
                      if (value <= 0.20) {
                        scale = Curves.easeOutBack.transform(value / 0.20) * 1.28;
                      } else if (value <= 0.35) {
                        final t = (value - 0.20) / 0.15;
                        scale = 1.28 - (0.28 * Curves.easeInOut.transform(t));
                      } else if (value <= 0.80) {
                        scale = 1.0;
                      } else {
                        final t = (value - 0.80) / 0.20;
                        scale = 1.0 - (0.25 * Curves.easeIn.transform(t));
                      }

                      final opacity = value >= 0.80
                          ? (1.0 - (value - 0.80) / 0.20).clamp(0.0, 1.0)
                          : 1.0;

                      // Subtle 3D tilt during pop-in that settles to 0
                      final tiltProgress = (1.0 - (value / 0.35).clamp(0.0, 1.0));
                      final matrix = Matrix4.identity()
                        ..setEntry(3, 2, 0.0018)
                        ..rotateY(0.32 * tiltProgress)
                        ..rotateX(-0.18 * tiltProgress)
                        ..rotateZ(-0.08 * tiltProgress);

                      return IgnorePointer(
                        child: Opacity(
                          opacity: opacity,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: matrix,
                            child: Transform.scale(
                              scale: scale.clamp(0.0, 1.4),
                              child: const _ThreeDHeart(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          if ((item.postType == 'leadership_nomination' ||
                  item.postType == 'leadership_winner') &&
              TimelineCardsConfigService
                  .instance
                  .currentConfig
                  .leadershipOpportunitiesEnabled)
            _buildLeadershipBanner(context, item, isDark),
          if (genieCelebration != null)
            GenieAutoWishBar(item: item, celebration: genieCelebration),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: TimelineInteractionBar(
              likesCount: _likesCount ?? item.likesCount,
              commentsCount: item.commentsCount,
              savesCount: _savesCount ?? item.savesCount,
              isLiked: _isLiked ?? item.isLikedByMe,
              isSaved: _isSaved ?? item.isSaved,
              onLikeTap: _handleLikeTap,
              onLikesCountTap: widget.onLikesCountTap,
              onCommentTap: widget.onCommentTap,
              onSaveTap: _handleSaveTap,
              onShareTap: widget.onShareTap,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: TimelinePostEngagementSection(
              item: item,
              onLikesCountTap: widget.onLikesCountTap,
              onCommentTap: widget.onCommentTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreeDHeart extends StatelessWidget {
  const _ThreeDHeart();

  @override
  Widget build(BuildContext context) {
    const double size = 96;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 3D depth extrusion + drop shadow
          Transform.translate(
            offset: const Offset(0, 5),
            child: const Icon(
              Icons.favorite_rounded,
              size: size,
              color: Color(0xFF9B0028),
              shadows: [
                Shadow(color: Color(0x88FF2554), blurRadius: 32),
                Shadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, 6)),
              ],
            ),
          ),
          // Main 3D-shaded gradient heart
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFF7597),
                Color(0xFFFF2554),
                Color(0xFFD9043D),
              ],
              stops: [0.0, 0.45, 1.0],
            ).createShader(bounds),
            child: const Icon(
              Icons.favorite_rounded,
              size: size,
              color: Colors.white,
            ),
          ),
          // Glossy specular highlight on the upper-left lobe
          Positioned(
            top: 22,
            left: 22,
            child: Transform.rotate(
              angle: -0.5,
              child: Container(
                width: 20,
                height: 11,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.65),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
