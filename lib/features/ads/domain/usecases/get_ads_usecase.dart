import 'package:unity/features/ads/domain/entities/ad_entity.dart';
import 'package:unity/features/ads/domain/repositories/ads_repository.dart';

class GetAdsUseCase {
  final AdsRepository repository;

  GetAdsUseCase(this.repository);

  Future<List<AdEntity>> call() async {
    return await repository.getAds();
  }
}
