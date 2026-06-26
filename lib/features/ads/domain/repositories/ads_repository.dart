import 'package:unity/features/ads/domain/entities/ad_entity.dart';

abstract class AdsRepository {
  Future<List<AdEntity>> getAds();
}
