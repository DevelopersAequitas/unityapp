import 'package:unity/features/ads/domain/entities/ad_entity.dart';
import 'package:unity/utils/media_url_utils.dart';

class AdModel extends AdEntity {
  const AdModel({
    required super.id,
    required super.title,
    required super.description,
    required super.imageUrl,
    required super.actionUrl,
  });

  factory AdModel.fromJson(Map<String, dynamic> json) {
    String parseString(dynamic value) {
      if (value == null) return '';
      final str = value.toString();
      if (str == 'null') return '';
      return str;
    }

    return AdModel(
      id: parseString(json['id'] ?? json['ad_id']),
      title: parseString(json['title']),
      description: parseString(json['description']),
      imageUrl: MediaUrlUtils.resolveMediaUrl(parseString(json['image_url'] ?? json['image'])),
      actionUrl: parseString(json['action_url'] ?? json['link']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'action_url': actionUrl,
    };
  }
}
