import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';

abstract class MaintenanceRepository {
  Future<MaintenanceEntity> getMaintenanceStatus();
}
