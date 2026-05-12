import 'package:unity/services/connection_service.dart';

class AcceptConnectionRequestUseCase {
  final ConnectionService service;
  AcceptConnectionRequestUseCase(this.service);

  Future<void> call(String requesterId) async {
    await service.acceptConnectionRequest(requesterId);
  }
}
