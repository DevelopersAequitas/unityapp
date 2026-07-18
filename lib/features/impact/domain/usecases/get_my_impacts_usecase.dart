import 'package:unity/features/impact/domain/entities/my_impacts_response.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class GetMyImpactsUseCase {
  final ImpactRepository repository;

  GetMyImpactsUseCase(this.repository);

  Future<MyImpactsResponse> call({int page = 1}) async {
    return await repository.fetchMyImpacts(page: page);
  }
}
