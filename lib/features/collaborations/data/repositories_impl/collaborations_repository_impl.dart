import '../../domain/entities/collaboration_params.dart';
import '../../domain/entities/collaboration.dart';
import '../../domain/entities/collaboration_type.dart';
import '../../domain/entities/industry.dart';
import '../../domain/repositories/collaborations_repository.dart';
import '../datasources/collaborations_remote_data_source.dart';

class CollaborationsRepositoryImpl implements CollaborationsRepository {
  final CollaborationsRemoteDataSource remoteDataSource;

  CollaborationsRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<IndustryParent>> getIndustriesTree() {
    return remoteDataSource.getIndustriesTree();
  }

  @override
  Future<List<CollaborationType>> getCollaborationTypes() {
    return remoteDataSource.getCollaborationTypes();
  }

  @override
  Future<void> submitCollaboration(CollaborationParams params) {
    return remoteDataSource.submitCollaboration(params);
  }

  @override
  Future<List<Collaboration>> getCollaborationHistory() {
    return remoteDataSource.getCollaborationHistory();
  }

  @override
  Future<void> acceptCollaboration(String collaborationId) {
    return remoteDataSource.acceptCollaboration(collaborationId);
  }
}
