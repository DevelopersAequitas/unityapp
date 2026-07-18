import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/services/peer_service.dart';
import 'package:unity/models/post_model.dart';

/// PostFeedBloc - Business Logic Component for Post Feed
/// 
/// Handles fetching and managing posts from the API feed.
class PostFeedBloc extends Bloc<PostFeedEvent, PostFeedState> {
  final PostService _postService = PostService();
  final PeerService _peerService = PeerService();

  PostFeedBloc() : super(const PostFeedInitial()) {
    on<FetchPostsEvent>(_onFetchPosts);
    on<RefreshPostsEvent>(_onRefreshPosts);
    on<LoadMorePostsEvent>(_onLoadMorePosts);
    on<ToggleLikeEvent>(_onToggleLike);
    on<DeletePostEvent>(_onDeletePost);
    on<BlockUserEvent>(_onBlockUser);
  }

  /// Handles FetchPostsEvent
  Future<void> _onFetchPosts(
    FetchPostsEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    final page = event.page ?? 1;

    // 1. Emit cached posts first for instant UI response if page is 1 and not loaded yet
    if (page == 1 && state is! PostFeedLoaded) {
      try {
        final cacheResult = await _postService.getCachedPosts(page: 1);
        if (cacheResult['success'] == true) {
          final data = cacheResult['data'];
          final items = data['items'] as List<dynamic>? ?? [];
          final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

          final posts = items
              .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
              .toList();

          final currentPage = pagination['current_page'] as int? ?? 1;
          final lastPage = pagination['last_page'] as int? ?? 1;
          final hasMore = currentPage < lastPage;

          if (posts.isNotEmpty) {
            emit(PostFeedLoaded(
              posts: posts,
              currentPage: currentPage,
              lastPage: lastPage,
              hasMore: hasMore,
            ));
          }
        }
      } catch (_) {}
    }

    if (state is! PostFeedLoaded) {
      emit(const PostFeedLoading());
    }

    try {
      final result = await _postService.fetchPosts(page: page);

      if (result['success'] == true) {
        final data = result['data'];
        final items = data['items'] as List<dynamic>? ?? [];
        final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

        final posts = items
            .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
            .toList();

        final currentPage = pagination['current_page'] as int? ?? 1;
        final lastPage = pagination['last_page'] as int? ?? 1;
        final hasMore = currentPage < lastPage;

        emit(PostFeedLoaded(
          posts: posts,
          currentPage: currentPage,
          lastPage: lastPage,
          hasMore: hasMore,
        ));
      } else {
        if (state is! PostFeedLoaded) {
          final msg = result['message'] ?? 'Failed to fetch posts';
          debugPrint('[PostFeedBloc] Error fetching posts: $msg');
          emit(PostFeedError(msg));
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[PostFeedBloc] Exception in fetchPosts: $e\n$stackTrace');
      if (state is! PostFeedLoaded) {
        emit(PostFeedError('Error: ${e.toString()}'));
      }
    }
  }

  /// Handles RefreshPostsEvent (pull to refresh)
  Future<void> _onRefreshPosts(
    RefreshPostsEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    // Keep current posts while refreshing
    if (state is PostFeedLoaded) {
      final currentState = state as PostFeedLoaded;
      emit(currentState.copyWith(isLoadingMore: true));
    }

    try {
      final result = await _postService.fetchPosts(page: 1);

      if (result['success'] == true) {
        final data = result['data'];
        final items = data['items'] as List<dynamic>? ?? [];
        final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

        final posts = items
            .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
            .toList();

        final currentPage = pagination['current_page'] as int? ?? 1;
        final lastPage = pagination['last_page'] as int? ?? 1;
        final hasMore = currentPage < lastPage;

        emit(PostFeedLoaded(
          posts: posts,
          currentPage: currentPage,
          lastPage: lastPage,
          hasMore: hasMore,
        ));
      } else {
        // Restore previous state on error
        if (state is PostFeedLoaded) {
          final currentState = state as PostFeedLoaded;
          emit(currentState.copyWith(isLoadingMore: false));
        } else {
          final msg = result['message'] ?? 'Failed to refresh posts';
          debugPrint('[PostFeedBloc] Error refreshing posts: $msg');
          emit(PostFeedError(msg));
        }
      }
    } catch (e, stackTrace) {
      debugPrint('[PostFeedBloc] Exception in refreshPosts: $e\n$stackTrace');
      // Restore previous state on error
      if (state is PostFeedLoaded) {
        final currentState = state as PostFeedLoaded;
        emit(currentState.copyWith(isLoadingMore: false));
      } else {
        emit(PostFeedError('Error: ${e.toString()}'));
      }
    } finally {
      // Always complete the completer if provided
      if (!(event.completer?.isCompleted ?? true)) {
        event.completer?.complete();
      }
    }
  }

  /// Handles LoadMorePostsEvent (pagination)
  Future<void> _onLoadMorePosts(
    LoadMorePostsEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    if (state is! PostFeedLoaded) return;

    final currentState = state as PostFeedLoaded;
    
    // Don't load more if already loading or no more pages
    if (currentState.isLoadingMore || !currentState.hasMore) return;

    emit(currentState.copyWith(isLoadingMore: true));

    try {
      final nextPage = currentState.currentPage + 1;
      final result = await _postService.fetchPosts(page: nextPage);

      if (result['success'] == true) {
        final data = result['data'];
        final items = data['items'] as List<dynamic>? ?? [];
        final pagination = data['pagination'] as Map<String, dynamic>? ?? {};

        final newPosts = items
            .map((item) => PostModel.fromJson(item as Map<String, dynamic>))
            .toList();

        final currentPage = pagination['current_page'] as int? ?? nextPage;
        final lastPage = pagination['last_page'] as int? ?? 1;
        final hasMore = currentPage < lastPage;

        final combinedPosts = [...currentState.posts, ...newPosts];

        emit(PostFeedLoaded(
          posts: combinedPosts,
          currentPage: currentPage,
          lastPage: lastPage,
          hasMore: hasMore,
          isLoadingMore: false,
        ));
      } else {
        debugPrint('[PostFeedBloc] Error loading more posts: ${result['message']}');
        emit(currentState.copyWith(isLoadingMore: false));
      }
    } catch (e, stackTrace) {
      debugPrint('[PostFeedBloc] Exception in loadMorePosts: $e\n$stackTrace');
      emit(currentState.copyWith(isLoadingMore: false));
    }
  }

  /// Handles ToggleLikeEvent (optimistic like/unlike update)
  Future<void> _onToggleLike(
    ToggleLikeEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    if (state is! PostFeedLoaded) return;

    final currentState = state as PostFeedLoaded;
    
    // Find the post and update it optimistically
    final postIndex = currentState.posts.indexWhere((p) => p.id == event.postId);
    if (postIndex == -1) return;

    final post = currentState.posts[postIndex];
    final currentIsLiked = post.isLiked;
    final newIsLiked = !currentIsLiked;
    
    // Calculate new like count based on current state
    // If currently liked and user unlikes: decrease count
    // If currently not liked and user likes: increase count
    final newLikesCount = newIsLiked 
        ? post.likes + 1  // User is liking (was not liked before)
        : (post.likes > 0 ? post.likes - 1 : 0);  // User is unliking (was liked before)

    // Create updated post list with optimistic update
    final updatedPosts = List<PostModel>.from(currentState.posts);
    updatedPosts[postIndex] = post.copyWith(
      isLiked: newIsLiked,
      likes: newLikesCount,
    );

    // Immediately emit updated state (optimistic update)
    emit(currentState.copyWith(posts: updatedPosts));

    // Make API call in background
    try {
      Map<String, dynamic> result;
      if (newIsLiked) {
        result = await _postService.likePost(event.postId);
      } else {
        result = await _postService.unlikePost(event.postId);
      }

      // If API call fails, revert the optimistic update
      if (result['success'] != true) {
        final revertedPosts = List<PostModel>.from(currentState.posts);
        revertedPosts[postIndex] = post; // Restore original post
        emit(currentState.copyWith(posts: revertedPosts));
      } else {
        // API call succeeded, update with server response
        final likeCount = result['like_count'] as int?;
        if (likeCount != null) {
          final finalPosts = List<PostModel>.from(updatedPosts);
          finalPosts[postIndex] = finalPosts[postIndex].copyWith(
            likes: likeCount,
          );
          emit(currentState.copyWith(posts: finalPosts));
        } else {
          // If like_count not in response, refresh to get accurate count
          add(const RefreshPostsEvent());
        }
      }
    } catch (e) {
      // On error, revert the optimistic update
      final revertedPosts = List<PostModel>.from(currentState.posts);
      revertedPosts[postIndex] = post; // Restore original post
      emit(currentState.copyWith(posts: revertedPosts));
    }
  }

  /// Handles DeletePostEvent
  Future<void> _onDeletePost(
    DeletePostEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    if (state is! PostFeedLoaded) return;

    final currentState = state as PostFeedLoaded;
    
    // Find the post to delete
    final postIndex = currentState.posts.indexWhere((p) => p.id == event.postId);
    if (postIndex == -1) return;

    // Optimistically remove the post from the list
    final updatedPosts = List<PostModel>.from(currentState.posts);
    updatedPosts.removeAt(postIndex);
    
    // Immediately emit updated state (optimistic update)
    emit(currentState.copyWith(posts: updatedPosts));

    // Make API call in background
    try {
      final result = await _postService.deletePost(event.postId);

      // If API call fails, restore the post
      if (result['success'] != true) {
        final restoredPosts = List<PostModel>.from(currentState.posts);
        emit(currentState.copyWith(posts: restoredPosts));
      }
      // If successful, the post remains removed (already done optimistically)
    } catch (e) {
      // On error, restore the post
      final restoredPosts = List<PostModel>.from(currentState.posts);
      emit(currentState.copyWith(posts: restoredPosts));
    }
  }

  /// Handles BlockUserEvent
  Future<void> _onBlockUser(
    BlockUserEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    if (state is! PostFeedLoaded) return;

    final currentState = state as PostFeedLoaded;
    
    // Optimistically remove all posts from this user
    final updatedPosts = currentState.posts.where((p) => p.userId != event.userId).toList();
    
    // Immediately emit updated state
    emit(currentState.copyWith(posts: updatedPosts));

    // Make API call
    try {
      final success = await _peerService.blockPeer(event.userId);
      
      // If API fails, we could potentially refresh the feed to restore posts if necessary,
      // but usually blocking is a one-way action and failure is rare.
      if (!success) {
        // Optionally refresh if block failed
        // add(const RefreshPostsEvent());
      }
    } catch (e) {
      // Handle error
    }
  }
}

