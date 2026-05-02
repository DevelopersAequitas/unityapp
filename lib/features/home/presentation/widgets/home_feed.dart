import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/home/presentation/widgets/post_card/post_card.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/models/profile_model.dart';
import 'home_whats_on_your_mind_card.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

class HomeFeed extends StatefulWidget {
  final UserProfile? profile;
  final Function(PostModel) onLike;
  final Function(PostModel) onComment;
  final Function(PostModel) onShare;
  final Function(PostModel) onReport;
  final Function(PostModel) onBlock;
  final Function(PostModel) onDelete;

  const HomeFeed({
    super.key,
    this.profile,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onReport,
    required this.onBlock,
    required this.onDelete,
  });

  @override
  State<HomeFeed> createState() => HomeFeedState();
}

class HomeFeedState extends State<HomeFeed> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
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

          return RefreshIndicator(
            onRefresh: () {
              final completer = Completer<void>();
              context.read<PostFeedBloc>().add(
                RefreshPostsEvent(completer: completer),
              );
              return completer.future;
            },
            child: ListView.builder(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: state.posts.length + 1 + (state.isLoadingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return HomeWhatsOnYourMindCard(
                    avatarUrl: widget.profile?.avatar ?? '',
                    fullName: widget.profile?.fullName,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CreatePostScreen(),
                        ),
                      );
                    },
                  );
                }

                final bool hasLoadingMore = state.isLoadingMore;
                final int lastIndex =
                    state.posts.length + (hasLoadingMore ? 1 : 0);

                if (hasLoadingMore && index == lastIndex) {
                  return const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final post = state.posts[index - 1];
                return PostCard(
                  post: post,
                  onLike: () => widget.onLike(post),
                  onComment: () => widget.onComment(post),
                  onShare: () => widget.onShare(post),
                  onReport: () => widget.onReport(post),
                  onDelete: () => widget.onDelete(post),
                  onBlock: () => widget.onBlock(post),
                  currentUserId: widget.profile?.id,
                );
              },
            ),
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
        _buildTopAvatarsShimmer(),
        const SizedBox(height: 24),
        _buildContentBlockShimmer(),
        const SizedBox(height: 24),
        _buildContentBlockShimmer(),
      ],
    );
  }

  Widget _buildTopAvatarsShimmer() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(5, (index) {
          return const ShimmerContainer(
            width: 64,
            height: 64,
            borderRadius: 32,
          );
        }),
      ),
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
