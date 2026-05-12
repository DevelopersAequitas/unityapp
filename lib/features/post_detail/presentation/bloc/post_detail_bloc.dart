import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/models/post_model.dart';
import '../../domain/repositories/post_detail_repository.dart';
import 'post_detail_event.dart';
import 'post_detail_state.dart';

class PostDetailBloc extends Bloc<PostDetailEvent, PostDetailState> {
  final PostDetailRepository repository;
  final PostModel initialPost;

  PostDetailBloc({
    required this.repository,
    required this.initialPost,
  }) : super(PostDetailInitial()) {
    on<LoadPostDetails>(_onLoadPostDetails);
    on<LikePostRequested>(_onLikePostRequested);
    on<AddCommentRequested>(_onAddCommentRequested);
    on<DeletePostRequested>(_onDeletePostRequested);
    on<ToggleLikesVisibility>(_onToggleLikesVisibility);
    on<BlockUserRequested>(_onBlockUserRequested);
  }

  Future<void> _onLoadPostDetails(
    LoadPostDetails event,
    Emitter<PostDetailState> emit,
  ) async {
    emit(PostDetailSuccess(
      post: initialPost,
      isLoadingComments: true,
      isLoadingLikes: true,
      currentUserId: event.currentUserId,
      currentUserDisplayName: event.currentUserDisplayName,
    ));

    try {
      final results = await Future.wait([
        repository.getComments(initialPost.id),
        repository.getLikes(initialPost.id),
        repository.getCurrentUser(),
      ]);

      final comments = results[0] as List<CommentModel>;
      final likes = results[1] as List<LikeModel>;
      final userData = results[2] as Map<String, String?>;

      if (state is PostDetailSuccess) {
        emit((state as PostDetailSuccess).copyWith(
          comments: comments,
          likes: likes,
          isLoadingComments: false,
          isLoadingLikes: false,
          currentUserId: (userData['id']?.isNotEmpty == true) ? userData['id'] : event.currentUserId,
          currentUserDisplayName: (userData['displayName']?.isNotEmpty == true) ? userData['displayName'] : event.currentUserDisplayName,
        ));
      }
    } catch (e) {
      if (state is PostDetailSuccess) {
        emit((state as PostDetailSuccess).copyWith(
          isLoadingComments: false,
          isLoadingLikes: false,
          error: e.toString(),
        ));
      } else {
        emit(PostDetailError(e.toString()));
      }
    }
  }

  Future<void> _onLikePostRequested(
    LikePostRequested event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state is! PostDetailSuccess) return;
    final currentState = state as PostDetailSuccess;
    if (currentState.isLiking) return;

    final originalPost = currentState.post;
    final isLiked = !originalPost.isLiked;
    final likesCount = isLiked ? originalPost.likes + 1 : originalPost.likes - 1;

    // Optimistic update
    emit(currentState.copyWith(
      isLiking: true,
      post: originalPost.copyWith(isLiked: isLiked, likes: likesCount),
    ));

    try {
      final newLikeCount = isLiked 
          ? await repository.likePost(originalPost.id)
          : await repository.unlikePost(originalPost.id);
      
      final updatedLikes = await repository.getLikes(originalPost.id);

      emit(currentState.copyWith(
        isLiking: false,
        post: originalPost.copyWith(isLiked: isLiked, likes: newLikeCount),
        likes: updatedLikes,
      ));
    } catch (e) {
      // Revert optimistic update
      emit(currentState.copyWith(
        isLiking: false,
        post: originalPost,
        error: 'Failed to update like',
      ));
    }
  }

  Future<void> _onAddCommentRequested(
    AddCommentRequested event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state is! PostDetailSuccess) return;
    final currentState = state as PostDetailSuccess;
    if (currentState.isAddingComment) return;

    emit(currentState.copyWith(isAddingComment: true));

    try {
      await repository.addComment(currentState.post.id, event.content);
      final updatedComments = await repository.getComments(currentState.post.id);

      emit(currentState.copyWith(
        isAddingComment: false,
        comments: updatedComments,
        post: currentState.post.copyWith(comments: currentState.post.comments + 1),
      ));
    } catch (e) {
      emit(currentState.copyWith(
        isAddingComment: false,
        error: e.toString(),
      ));
    }
  }

  Future<void> _onDeletePostRequested(
    DeletePostRequested event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state is! PostDetailSuccess) return;
    final currentState = state as PostDetailSuccess;

    try {
      await repository.deletePost(currentState.post.id);
      emit(currentState.copyWith(isDeleted: true));
    } catch (e) {
      emit(currentState.copyWith(error: 'Failed to delete post'));
    }
  }

  void _onToggleLikesVisibility(
    ToggleLikesVisibility event,
    Emitter<PostDetailState> emit,
  ) {
    if (state is! PostDetailSuccess) return;
    final currentState = state as PostDetailSuccess;
    emit(currentState.copyWith(showLikesList: !currentState.showLikesList));
  }

  Future<void> _onBlockUserRequested(
    BlockUserRequested event,
    Emitter<PostDetailState> emit,
  ) async {
    if (state is! PostDetailSuccess) return;
    final currentState = state as PostDetailSuccess;

    try {
      final success = await repository.blockUser(currentState.post.userId);
      if (success) {
        emit(currentState.copyWith(isDeleted: true)); // Popping back on block too
      } else {
        emit(currentState.copyWith(error: 'Failed to block user'));
      }
    } catch (e) {
      emit(currentState.copyWith(error: 'Error blocking user'));
    }
  }
}
