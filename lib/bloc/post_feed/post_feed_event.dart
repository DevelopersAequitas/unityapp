import 'dart:async';
import 'package:equatable/equatable.dart';

/// PostFeedEvent - Events for PostFeedBloc
abstract class PostFeedEvent extends Equatable {
  const PostFeedEvent();

  @override
  List<Object?> get props => [];
}

/// FetchPostsEvent - Event to fetch posts from API
class FetchPostsEvent extends PostFeedEvent {
  final int? page;
  
  const FetchPostsEvent({this.page});

  @override
  List<Object?> get props => [page];
}

/// RefreshPostsEvent - Event to refresh posts (pull to refresh)
class RefreshPostsEvent extends PostFeedEvent {
  final Completer<void>? completer;

  const RefreshPostsEvent({this.completer});

  @override
  List<Object?> get props => [completer];
}

/// LoadMorePostsEvent - Event to load more posts (pagination)
class LoadMorePostsEvent extends PostFeedEvent {
  const LoadMorePostsEvent();
}

/// ToggleLikeEvent - Event to toggle like/unlike on a post (optimistic update)
class ToggleLikeEvent extends PostFeedEvent {
  final String postId;
  final bool isLiked; // Current like status before toggle
  
  const ToggleLikeEvent({
    required this.postId,
    required this.isLiked,
  });

  @override
  List<Object?> get props => [postId, isLiked];
}

/// DeletePostEvent - Event to delete a post
class DeletePostEvent extends PostFeedEvent {
  final String postId;
  
  const DeletePostEvent({
    required this.postId,
  });

  @override
  List<Object?> get props => [postId];
}

/// BlockUserEvent - Event to block a user and remove their posts from feed
class BlockUserEvent extends PostFeedEvent {
  final String userId;
  
  const BlockUserEvent({
    required this.userId,
  });

  @override
  List<Object?> get props => [userId];
}



