import '../entities/planner_task_details.dart';
import '../repositories/planner_repository.dart';

class UploadPlannerAttachmentUseCase {
  final PlannerRepository repository;

  const UploadPlannerAttachmentUseCase(this.repository);

  Future<PlannerAttachment> call(String filePath) =>
      repository.uploadAttachment(filePath);
}
