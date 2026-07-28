import 'package:unity/models/connection_model.dart';
import 'package:unity/services/connection_service.dart';

class GetIncomingRequestsUseCase {
  final ConnectionService service;
  GetIncomingRequestsUseCase(this.service);

  Future<List<ConnectionRequestModel>> call() async {
    final requests = await service.getConnectionRequests();
    return requests.map((req) {
      return ConnectionRequestModel(
        id: req.id,
        name: req.requester.displayName,
        avatar: req.requester.profilePhotoUrl ?? '',
        message: 'Would like to connect with you!',
        timestamp: req.createdAt,
        memberId: req.requester.id,
        medalRank: req.requester.medalRank,
        company: req.requester.companyName,
        city: req.requester.city,
        profileMatch: req.profileMatch,
        designation: req.requester.designation,
        category: req.requester.category,
        lifeImpactedCount: req.requester.lifeImpactedCount,
      );
    }).toList();
  }
}
