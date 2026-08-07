import 'package:unity/models/post_model.dart';
import '../../domain/entities/requirement.dart';
import '../../domain/repositories/requirement_repository.dart';
import '../datasources/requirement_remote_data_source.dart';

class RequirementRepositoryImpl implements RequirementRepository {
  final RequirementRemoteDataSource remoteDataSource;

  RequirementRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<Requirement>> getIncompletedRequirements() {
    return remoteDataSource.getIncompletedRequirements();
  }

  @override
  Future<List<Requirement>> getMyRequirements() {
    return remoteDataSource.getMyRequirements();
  }

  @override
  Future<void> completeRequirement(String id, {String? subject}) {
    return remoteDataSource.completeRequirement(id, subject: subject);
  }

  @override
  Future<void> createRequirement({
    required String subject,
    required String description,
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  }) {
    return remoteDataSource.createRequirement(
      subject: subject,
      description: description,
      category: category,
      regionLabel: regionLabel,
      cityName: cityName,
      mediaId: mediaId,
    );
  }

  @override
  Future<void> fulfillRequirement(String id, String message) {
    return remoteDataSource.fulfillRequirement(id, message);
  }

  @override
  Future<Requirement> getRequirementById(String id) {
    return remoteDataSource.getRequirementById(id);
  }

  @override
  Future<List<CommentModel>> getRequirementComments(String id, {String? postId}) {
    return remoteDataSource.getRequirementComments(id, postId: postId);
  }

  @override
  Future<CommentModel> addRequirementComment(String id, String comment, {String? postId}) {
    return remoteDataSource.addRequirementComment(id, comment, postId: postId);
  }
}
