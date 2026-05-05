import 'package:equatable/equatable.dart';

abstract class PostDetailEvent extends Equatable {
  const PostDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadPostDetails extends PostDetailEvent {
  final String? currentUserId;
  final String? currentUserDisplayName;

  const LoadPostDetails({this.currentUserId, this.currentUserDisplayName});

  @override
  List<Object?> get props => [currentUserId, currentUserDisplayName];
}

class LikePostRequested extends PostDetailEvent {
  const LikePostRequested();
}

class AddCommentRequested extends PostDetailEvent {
  final String content;
  const AddCommentRequested(this.content);

  @override
  List<Object?> get props => [content];
}

class DeletePostRequested extends PostDetailEvent {
  const DeletePostRequested();
}

class ToggleLikesVisibility extends PostDetailEvent {
  const ToggleLikesVisibility();
}

class BlockUserRequested extends PostDetailEvent {
  const BlockUserRequested();
}
