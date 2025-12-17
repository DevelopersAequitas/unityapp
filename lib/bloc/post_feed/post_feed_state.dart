import 'package:equatable/equatable.dart';
import 'package:unity/models/post_model.dart';

/// PostFeedState - States for PostFeedBloc
abstract class PostFeedState extends Equatable {
  const PostFeedState();

  @override
  List<Object?> get props => [];
}

/// PostFeedInitial - Initial state
class PostFeedInitial extends PostFeedState {
  const PostFeedInitial();
}

/// PostFeedLoading - Loading state
class PostFeedLoading extends PostFeedState {
  const PostFeedLoading();
}

/// PostFeedLoaded - Successfully loaded posts
class PostFeedLoaded extends PostFeedState {
  final List<PostModel> posts;
  final int currentPage;
  final int lastPage;
  final bool hasMore;
  final bool isLoadingMore;

  const PostFeedLoaded({
    required this.posts,
    required this.currentPage,
    required this.lastPage,
    this.hasMore = true,
    this.isLoadingMore = false,
  });

  PostFeedLoaded copyWith({
    List<PostModel>? posts,
    int? currentPage,
    int? lastPage,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return PostFeedLoaded(
      posts: posts ?? this.posts,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }

  @override
  List<Object?> get props => [posts, currentPage, lastPage, hasMore, isLoadingMore];
}

/// PostFeedError - Error state
class PostFeedError extends PostFeedState {
  final String message;

  const PostFeedError(this.message);

  @override
  List<Object?> get props => [message];
}



