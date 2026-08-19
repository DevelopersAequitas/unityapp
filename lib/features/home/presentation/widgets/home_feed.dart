import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/my_circles/my_circles_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/profile_model.dart';
import 'home_stats_cards.dart';
import 'home_activity_shortcuts.dart';
import 'home_connections_section.dart';
import 'home_match_suggestions.dart';
import 'get_started_checklist.dart';
import 'package:unity/bloc/my_circles/my_circles_state.dart';
import 'package:unity/features/brand_partners/presentation/widgets/brand_partners_carousel.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/services/notification_navigation_service.dart';
// Ads feature integration
import 'package:unity/features/ads/presentation/bloc/ads_bloc.dart';
import 'package:unity/features/ads/presentation/bloc/ads_state.dart';
import 'package:unity/features/ads/domain/entities/ad_entity.dart';
import 'package:unity/features/ads/presentation/widgets/ad_card.dart';
import 'package:unity/services/app_config_service.dart';

class HomeFeed extends StatefulWidget {
  final UserProfile? profile;
  final Function(PostModel) onLike;
  final Function(PostModel) onComment;
  final Function(PostModel) onShare;
  final Function(PostModel) onReport;
  final Function(PostModel) onBlock;
  final Function(PostModel) onDelete;
  final Function(PostModel)? onEdit;
  final int? livesImpacted;
  final int? coins;

  const HomeFeed({
    super.key,
    this.profile,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onReport,
    required this.onBlock,
    required this.onDelete,
    this.onEdit,
    this.livesImpacted = 0,
    this.coins = 0,
  });

  @override
  State<HomeFeed> createState() => HomeFeedState();
}

class HomeFeedState extends State<HomeFeed> {
  final ScrollController _scrollController = ScrollController();
  bool _showChecklist = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _checkChecklistVisibility();
    AppConfigService.instance.fetchFromServer();
  }

  Future<void> _checkChecklistVisibility() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateTime.now().toIso8601String().substring(0, 10);
      final lastShownStr = prefs.getString('last_checklist_shown_date');

      if (lastShownStr != todayStr) {
        if (mounted) {
          setState(() {
            _showChecklist = true;
          });
        }
        await prefs.setString('last_checklist_shown_date', todayStr);
      }
    } catch (e) {
      debugPrint('Error checking checklist visibility: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = context.read<PostFeedBloc>().state;
      if (state is PostFeedLoaded && state.hasMore && !state.isLoadingMore) {
        context.read<PostFeedBloc>().add(const LoadMorePostsEvent());
      }
    }
  }

  void scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PostFeedBloc, PostFeedState>(
      listener: (context, state) {
        if (state is PostFeedError) {
          AppSnackBar.showError(context, state.message);
        }
      },
      builder: (context, state) {
        if (state is PostFeedLoading) {
          return _buildShimmerLoader();
        } else if (state is PostFeedLoaded) {
          if (state.posts.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                context.read<PostFeedBloc>().add(const RefreshPostsEvent());
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: Center(
                      child: Text(
                        'No Posts Yet.',
                        style: AppTypography.bodyLarge.copyWith(
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return BlocBuilder<AdsBloc, AdsState>(
            builder: (context, adsState) {
              final List<AdEntity> ads = adsState is AdsLoaded
                  ? adsState.ads
                  : [];
              final List<dynamic> items = [];
              items.add(
                'stats_cards',
              ); // Placeholder for HomeStatsCards at index 0
              if (_showChecklist) {
                items.add('get_started_checklist');
              }
              items.add('activity_shortcuts');
              if (AppConfigService.instance.isFeatureEnabled('connections_section')) {
                items.add('connections_section');
              }
              if (AppConfigService.instance.isFeatureEnabled('brand_partners')) {
                items.add('brand_partners');
              }

              final random = Random(
                42,
              ); // Seeded random to ensure layout stability on rebuilds
               int postCount = 0;
              int adIndex = 0;
              int suggestionsOffset = 0;
              // First suggestion is after post 1. Next is after a random interval of 20 to 30 posts.
              int nextSuggestionPostCount = 1;

              for (final post in state.posts) {
                items.add(post);
                postCount++;

                // Insert match suggestions: first one is after the first post, then randomly every 20 to 30 posts
                if (AppConfigService.instance.isFeatureEnabled('match_suggestions') &&
                    postCount == nextSuggestionPostCount) {
                  items.add('match_suggestions_$suggestionsOffset');
                  suggestionsOffset += 5;

                  if (postCount == 1) {
                    nextSuggestionPostCount =
                        1 +
                        20 +
                        random.nextInt(11); // 20 to 30 posts after post 1
                  } else {
                    nextSuggestionPostCount =
                        postCount +
                        20 +
                        random.nextInt(
                          11,
                        ); // 20 to 30 posts after the current block
          return ListenableBuilder(
            listenable: AppConfigService.instance,
            builder: (context, _) {
              return BlocBuilder<AdsBloc, AdsState>(
                builder: (context, adsState) {
                  final List<AdEntity> ads = adsState is AdsLoaded
                      ? adsState.ads
                      : [];
                  final List<dynamic> items = [];
                  items.add(
                    'stats_cards',
                  ); // Placeholder for HomeStatsCards at index 0
                  if (_showChecklist) {
                    items.add('get_started_checklist');
                  }
                  items.add('activity_shortcuts');
                  items.add('connections_section');
                  if (AppConfigService.instance.isFeatureEnabled(
                    'brand_partners',
                  )) {
                    items.add('brand_partners');
                  }

                  if (state.posts.isEmpty) {
                    items.add('empty_posts_placeholder');
                  } else {
                    final random = Random(
                      42,
                    ); // Seeded random to ensure layout stability on rebuilds
                    int postCount = 0;
                    int adIndex = 0;
                    int suggestionsOffset = 0;
                    // First suggestion is after post 1. Next is after a random interval of 20 to 30 posts.
                    int nextSuggestionPostCount = 1;

                    for (final post in state.posts) {
                      items.add(post);
                      postCount++;

                      // Insert match suggestions: first one is after the first post, then randomly every 20 to 30 posts
                      if (postCount == nextSuggestionPostCount) {
                        items.add('match_suggestions_$suggestionsOffset');
                        suggestionsOffset += 5;

                        if (postCount == 1) {
                          nextSuggestionPostCount =
                              1 +
                              20 +
                              random.nextInt(11); // 20 to 30 posts after post 1
                        } else {
                          nextSuggestionPostCount =
                              postCount +
                              20 +
                              random.nextInt(
                                11,
                              ); // 20 to 30 posts after the current block
                        }
                      }

                      // Insert ads
                      bool shouldInsertAd = false;
                      if (postCount == 2) {
                        shouldInsertAd = true;
                      } else if (postCount == 5) {
                        shouldInsertAd = true;
                      } else if (postCount > 5 && (postCount - 5) % 5 == 0) {
                        shouldInsertAd = true;
                      }

                      if (shouldInsertAd &&
                          adIndex < ads.length &&
                          AppConfigService.instance.isFeatureEnabled('ads')) {
                        items.add(ads[adIndex]);
                        adIndex++;
                      }
                    }
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      final completer = Completer<void>();
                      context.read<PostFeedBloc>().add(
                        RefreshPostsEvent(completer: completer),
                      );
                      // Pull latest admin config in parallel
                      AppConfigService.instance.fetchFromServer();
                      return completer.future;
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      cacheExtent: 2000.0,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 200),
                      itemCount: items.length + (state.isLoadingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (state.isLoadingMore && index == items.length) {
                          return const Padding(
                            padding: EdgeInsets.all(12.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }

                        final item = items[index];

                        if (item == 'stats_cards') {
                          return HomeStatsCards(
                            livesImpacted: widget.livesImpacted ?? 0,
                            coins: widget.coins ?? 0,
                          );
                        }

                        if (item == 'get_started_checklist') {
                          final circlesState = context
                              .watch<MyCirclesBloc>()
                              .state;
                          final joinedCirclesCount =
                              circlesState is MyCirclesLoaded
                              ? circlesState.circles.length
                              : 0;
                          return GetStartedChecklist(
                            profile: widget.profile,
                            joinedCirclesCount: joinedCirclesCount,
                            onRefresh: () {
                              context.read<PostFeedBloc>().add(
                                const RefreshPostsEvent(),
                              );
                            },
                          );
                        }

                        if (item == 'test_buttons') {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: Card(
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: AppColor.cardBorder),
                              ),
                              color: AppColor.cardBackground,
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '🛠️ Test Notification Routing',
                                      style: AppTypography.titleSmall.copyWith(
                                        color: AppColor.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/newsletter',
                                                  });
                                            },
                                            child: const Text(
                                              'Newsletter',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/categories',
                                                  });
                                            },
                                            child: const Text(
                                              'Categories',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/impact-cycle',
                                                  });
                                            },
                                            child: const Text(
                                              'Impact Cycle',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/daily-summary',
                                                  });
                                            },
                                            child: const Text(
                                              'Daily Digest',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/industry-insights',
                                                  });
                                            },
                                            child: const Text(
                                              'Insights',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColor.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 8,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                            onPressed: () {
                                              NotificationNavigationService
                                                  .instance
                                                  .handleNotificationData({
                                                    'navigation_screen':
                                                        '/rewards-store',
                                                  });
                                            },
                                            child: const Text(
                                              'Rewards',
                                              style: TextStyle(fontSize: 12),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }

                        if (item == 'activity_shortcuts') {
                          return const HomeActivityShortcuts();
                        }

                        if (item == 'connections_section') {
                          return HomeConnectionsSection(
                            profile: widget.profile,
                          );
                        }

                        if (item == 'brand_partners') {
                          return const BrandPartnersCarousel();
                        }

                        if (item is String &&
                            item.startsWith('match_suggestions_')) {
                          final offsetStr = item.substring(
                            'match_suggestions_'.length,
                          );
                          final offset = int.tryParse(offsetStr) ?? 0;
                          return HomeMatchSuggestions(displayOffset: offset);
                        }

                        if (item is AdEntity) {
                          return AdCard(ad: item, screenName: 'HomeFeedScreen');
                        }

                        if (item == 'empty_posts_placeholder') {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24.0,
                              vertical: 40.0,
                            ),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: AppColor.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Iconsax.document_text,
                                      size: 28,
                                      color: AppColor.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'No Posts Yet',
                                    style: AppTypography.headingMedium.copyWith(
                                      color: AppColor.textPrimary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Pull down to refresh or share the first update with your network!',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColor.textSecondary,
                                      height: 1.4,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final post = item as PostModel;
                        return PostCard(
                          post: post,
                          onLike: () => widget.onLike(post),
                          onComment: () => widget.onComment(post),
                          onShare: () => widget.onShare(post),
                          onReport: () => widget.onReport(post),
                          onDelete: () => widget.onDelete(post),
                          onEdit: widget.onEdit != null
                              ? () => widget.onEdit!(post)
                              : null,
                          onBlock: () => widget.onBlock(post),
                          currentUserId: widget.profile?.id,
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        } else if (state is PostFeedError) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<PostFeedBloc>().add(const FetchPostsEvent());
            },
            child: ListView(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            state.message,
                            style: AppTypography.bodyLarge.copyWith(
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              context.read<PostFeedBloc>().add(
                                const FetchPostsEvent(),
                              );
                            },
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return _buildShimmerLoader();
      },
    );
  }

  Widget _buildShimmerLoader() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 80),
      children: [
        // _buildTopAvatarsShimmer(),
        // const SizedBox(height: 24),
        _buildContentBlockShimmer(),
        const SizedBox(height: 24),
        _buildContentBlockShimmer(),
      ],
    );
  }

  Widget _buildContentBlockShimmer() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerContainer(
            width: double.infinity,
            height: 220,
            borderRadius: 16,
          ),
          SizedBox(height: 16),
          ShimmerContainer(width: double.infinity, height: 14, borderRadius: 7),
          SizedBox(height: 12),
          ShimmerContainer(width: 220, height: 14, borderRadius: 7),
        ],
      ),
    );
  }
}
