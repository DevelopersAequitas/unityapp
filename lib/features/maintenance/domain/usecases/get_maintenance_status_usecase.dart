import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/domain/repositories/maintenance_repository.dart';

class GetMaintenanceStatusUseCase {
  final MaintenanceRepository repository;

  GetMaintenanceStatusUseCase(this.repository);

  Future<MaintenanceEntity> execute() async {
    return await repository.getMaintenanceStatus();
  }
}
