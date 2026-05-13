import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';
import '../repositories/circle_repository.dart';

class GetCircleMembersUseCase {
  final CircleRepository repository;

  GetCircleMembersUseCase(this.repository);

  Future<List<CircleMemberEntity>> call(String circleId) async {
    return await repository.getCircleMembers(circleId);
  }
}
