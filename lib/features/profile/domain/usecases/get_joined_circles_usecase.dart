import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/domain/repositories/profile_repository.dart';

class GetJoinedCirclesUseCase {
  final ProfileRepository repository;

  GetJoinedCirclesUseCase({required this.repository});

  Future<List<CircleJoinEntity>> call() async {
    return await repository.getJoinedCircles();
  }
}
