import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/timeline_item_entity.dart';
import '../utils/timeline_feed_composer.dart';
import 'timeline_card.dart';

class HomeTimelineFeed extends StatefulWidget {
  final List<TimelineItemEntity> items;
  final bool isLoadingMore;
  final bool autoPlay;
  final void Function(String postId, bool isLiked)? onLikeTap;
  final void Function(String postId, bool isSaved)? onSaveTap;

  const HomeTimelineFeed({
    super.key,
    required this.items,
    required this.isLoadingMore,
    this.autoPlay = true,
    this.onLikeTap,
    this.onSaveTap,
  });

  @override
  State<HomeTimelineFeed> createState() => _HomeTimelineFeedState();
}

class _HomeTimelineFeedState extends State<HomeTimelineFeed> {
  final TimelineFeedComposer _composer = TimelineFeedComposer();
  List<TimelineItemEntity>? _lastItems;
  List<InterleavedFeedItem> _composedFeed = [];

  List<InterleavedFeedItem> _getComposedFeed(List<TimelineItemEntity> posts) {
    if (_lastItems == null ||
        _lastItems!.length != posts.length ||
        (_lastItems!.isNotEmpty &&
            posts.isNotEmpty &&
            _lastItems!.first.id != posts.first.id)) {
      _lastItems = List.from(posts);
      _composedFeed = _composer.composeFeedFromContext(context, posts: posts);
    }
    return _composedFeed;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.dynamic_feed_outlined,
                size: 36,
                color: isDark
                    ? AppColor.darkTextSecondary
                    : AppColor.lightTextSecondary,
              ),
              const SizedBox(height: 8),
              Text(
                'No activity yet',
                style: AppTypography.titleMedium.copyWith(
                  color: isDark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final composed = _getComposedFeed(widget.items);
    final int totalCount = composed.length + (widget.isLoadingMore ? 1 : 0);

    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: totalCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == totalCount - 1 && widget.isLoadingMore) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        if (index >= composed.length) {
          return const SizedBox.shrink();
        }

        final slot = composed[index];

        if (slot.customWidget != null) {
          return slot.customWidget!;
        }

        final item = slot.postItem;
        if (item == null) {
          return const SizedBox.shrink();
        }

        return TimelineCard(
          item: item,
          autoPlay: widget.autoPlay,
          onLikeTap: widget.onLikeTap != null
              ? () => widget.onLikeTap!(item.id, item.isLikedByMe)
              : null,
          onSaveTap: widget.onSaveTap != null
              ? () => widget.onSaveTap!(item.id, item.isSaved)
              : null,
        );
      },
    );
  }
}
