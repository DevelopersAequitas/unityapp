import 'package:unity/models/post_model.dart';
import '../repositories/requirement_repository.dart';

class AddRequirementCommentUseCase {
  final RequirementRepository repository;

  AddRequirementCommentUseCase(this.repository);

  Future<CommentModel> execute(String id, String comment, {String? postId}) {
    return repository.addRequirementComment(id, comment, postId: postId);
  }
}
