import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/post_feed/post_feed_event.dart';
import 'package:unity/bloc/post_feed/post_feed_state.dart';
import 'package:unity/services/post_service.dart';
import 'package:unity/models/post_model.dart';

/// PostFeedBloc - Business Logic Component for Post Feed
/// 
/// Handles fetching and managing posts from the API feed.
class PostFeedBloc extends Bloc<PostFeedEvent, PostFeedState> {
  final PostService _postService = PostService();

  PostFeedBloc() : super(const PostFeedInitial()) {
    on<FetchPostsEvent>(_onFetchPosts);
    on<RefreshPostsEvent>(_onRefreshPosts);
    on<LoadMorePostsEvent>(_onLoadMorePosts);
  }

  /// Handles FetchPostsEvent
  Future<void> _onFetchPosts(
    FetchPostsEvent event,
    Emitter<PostFeedState> emit,
  ) async {
    emit(const PostFeedLoading());

    try {
      final page = event.page ?? 1;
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
        emit(PostFeedError(result['message'] ?? 'Failed to fetch posts'));
      }
    } catch (e) {
      emit(PostFeedError('Error: ${e.toString()}'));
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
          emit(PostFeedError(result['message'] ?? 'Failed to refresh posts'));
        }
      }
    } catch (e) {
      // Restore previous state on error
      if (state is PostFeedLoaded) {
        final currentState = state as PostFeedLoaded;
        emit(currentState.copyWith(isLoadingMore: false));
      } else {
        emit(PostFeedError('Error: ${e.toString()}'));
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

        emit(PostFeedLoaded(
          posts: [...currentState.posts, ...newPosts],
          currentPage: currentPage,
          lastPage: lastPage,
          hasMore: hasMore,
          isLoadingMore: false,
        ));
      } else {
        emit(currentState.copyWith(isLoadingMore: false));
      }
    } catch (e) {
      emit(currentState.copyWith(isLoadingMore: false));
    }
  }
}

