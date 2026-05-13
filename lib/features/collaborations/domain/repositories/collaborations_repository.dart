import '../entities/collaboration_type.dart';
import '../entities/industry.dart';
import '../entities/collaboration_params.dart';

abstract class CollaborationsRepository {
  Future<List<IndustryParent>> getIndustriesTree();
  Future<List<CollaborationType>> getCollaborationTypes();
  Future<void> submitCollaboration(CollaborationParams params);
}
