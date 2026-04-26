import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';
import 'package:unity/features/leadership_form/domain/repositories/leadership_form_repository.dart';

class GetLeadershipFormHistory {
  final LeadershipFormRepository repository;
  GetLeadershipFormHistory(this.repository);

  Future<List<LeadershipFormSubmission>> call() {
    return repository.getMySubmissions();
  }
}
