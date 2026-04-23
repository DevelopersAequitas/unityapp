import 'package:unity/features/leadership_form/data/datasources/leadership_form_remote_datasource.dart';
import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';
import 'package:unity/features/leadership_form/domain/repositories/leadership_form_repository.dart';

class LeadershipFormRepositoryImpl implements LeadershipFormRepository {
  final LeadershipFormRemoteDataSource remoteDataSource;
  LeadershipFormRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<LeadershipFormSubmission>> getMySubmissions() {
    return remoteDataSource.getMySubmissions();
  }
}
