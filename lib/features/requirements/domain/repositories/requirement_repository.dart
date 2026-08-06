import 'package:unity/models/post_model.dart';
import '../entities/requirement.dart';

abstract class RequirementRepository {
  Future<List<Requirement>> getIncompletedRequirements();
  Future<List<Requirement>> getMyRequirements();
  Future<void> completeRequirement(String id, {String? subject});
  Future<void> fulfillRequirement(String id, String message);
  Future<void> createRequirement({
    required String subject,
    required String description, 
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  });
  Future<Requirement> getRequirementById(String id);
  Future<List<CommentModel>> getRequirementComments(String id, {String? postId});
  Future<CommentModel> addRequirementComment(String id, String comment, {String? postId});
}
