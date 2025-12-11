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
  const RefreshPostsEvent();
}

/// LoadMorePostsEvent - Event to load more posts (pagination)
class LoadMorePostsEvent extends PostFeedEvent {
  const LoadMorePostsEvent();
}

