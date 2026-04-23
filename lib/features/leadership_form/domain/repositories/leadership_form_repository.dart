import 'package:unity/features/leadership_form/domain/entities/leadership_form_submission.dart';

abstract class LeadershipFormRepository {
  Future<List<LeadershipFormSubmission>> getMySubmissions();
}
