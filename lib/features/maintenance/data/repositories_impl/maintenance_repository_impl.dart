import 'package:unity/features/maintenance/data/datasources/maintenance_remote_data_source.dart';
import 'package:unity/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:unity/features/maintenance/domain/repositories/maintenance_repository.dart';

class MaintenanceRepositoryImpl implements MaintenanceRepository {
  final MaintenanceRemoteDataSource remoteDataSource;

  MaintenanceRepositoryImpl({required this.remoteDataSource});

  @override
  Future<MaintenanceEntity> getMaintenanceStatus() async {
    return await remoteDataSource.getMaintenanceStatus();
  }
}
