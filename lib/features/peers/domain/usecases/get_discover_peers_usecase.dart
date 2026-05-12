import 'package:unity/models/member_model.dart';
import 'package:unity/services/connection_service.dart';

class GetDiscoverPeersUseCase {
  final ConnectionService service;
  GetDiscoverPeersUseCase(this.service);

  Future<List<MemberListItem>> call({int page = 1}) async {
    return await service.getAllMembers(page: page);
  }
}
