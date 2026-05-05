import 'package:unity/models/post_model.dart';

abstract class PostDetailRepository {
  Future<List<CommentModel>> getComments(String postId);
  Future<List<LikeModel>> getLikes(String postId);
  Future<int> likePost(String postId);
  Future<int> unlikePost(String postId);
  Future<void> addComment(String postId, String content);
  Future<void> deletePost(String postId);
  Future<Map<String, String?>> getCurrentUser();
  Future<bool> blockUser(String userId);
}
