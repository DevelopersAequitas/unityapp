import 'package:unity/models/post_model.dart';
import '../repositories/requirement_repository.dart';

class GetRequirementCommentsUseCase {
  final RequirementRepository repository;

  GetRequirementCommentsUseCase(this.repository);

  Future<List<CommentModel>> execute(String id, {String? postId}) {
    return repository.getRequirementComments(id, postId: postId);
  }
}
