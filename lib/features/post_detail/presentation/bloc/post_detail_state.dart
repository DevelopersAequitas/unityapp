import 'package:equatable/equatable.dart';
import 'package:unity/models/post_model.dart';

abstract class PostDetailState extends Equatable {
  const PostDetailState();

  @override
  List<Object?> get props => [];
}

class PostDetailInitial extends PostDetailState {}

class PostDetailLoading extends PostDetailState {}

class PostDetailSuccess extends PostDetailState {
  final PostModel post;
  final List<CommentModel> comments;
  final List<LikeModel> likes;
  final bool isLoadingComments;
  final bool isLoadingLikes;
  final bool isLiking;
  final bool isAddingComment;
  final bool showLikesList;
  final String? error;
  final bool isDeleted;
  final String? currentUserId;
  final String? currentUserDisplayName;

  const PostDetailSuccess({
    required this.post,
    this.comments = const [],
    this.likes = const [],
    this.isLoadingComments = false,
    this.isLoadingLikes = false,
    this.isLiking = false,
    this.isAddingComment = false,
    this.showLikesList = false,
    this.error,
    this.isDeleted = false,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  PostDetailSuccess copyWith({
    PostModel? post,
    List<CommentModel>? comments,
    List<LikeModel>? likes,
    bool? isLoadingComments,
    bool? isLoadingLikes,
    bool? isLiking,
    bool? isAddingComment,
    bool? showLikesList,
    String? error,
    bool? isDeleted,
    String? currentUserId,
    String? currentUserDisplayName,
  }) {
    return PostDetailSuccess(
      post: post ?? this.post,
      comments: comments ?? this.comments,
      likes: likes ?? this.likes,
      isLoadingComments: isLoadingComments ?? this.isLoadingComments,
      isLoadingLikes: isLoadingLikes ?? this.isLoadingLikes,
      isLiking: isLiking ?? this.isLiking,
      isAddingComment: isAddingComment ?? this.isAddingComment,
      showLikesList: showLikesList ?? this.showLikesList,
      error: error, // Intentional: clear error if not provided
      isDeleted: isDeleted ?? this.isDeleted,
      currentUserId: currentUserId ?? this.currentUserId,
      currentUserDisplayName: currentUserDisplayName ?? this.currentUserDisplayName,
    );
  }

  @override
  List<Object?> get props => [
        post,
        comments,
        likes,
        isLoadingComments,
        isLoadingLikes,
        isLiking,
        isAddingComment,
        showLikesList,
        error,
        isDeleted,
        currentUserId,
        currentUserDisplayName,
      ];
}

class PostDetailError extends PostDetailState {
  final String message;
  const PostDetailError(this.message);

  @override
  List<Object?> get props => [message];
}
