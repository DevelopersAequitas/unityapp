import 'package:unity/features/profile/domain/repositories/profile_repository.dart';
import 'package:unity/models/connection_model.dart';

class GetMyConnectionsUseCase {
  final ProfileRepository repository;
  GetMyConnectionsUseCase(this.repository);

  Future<List<ConnectionModel>> call() async {
    return await repository.getMyConnections();
  }
}
