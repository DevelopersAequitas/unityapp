import 'package:unity/features/circle_join/domain/entities/circle_category.dart';

class CircleCategoryModel extends CircleCategoryEntity {
  CircleCategoryModel({
    required super.id,
    required super.name,
    super.slug,
    super.circleKey,
    required super.level,
    super.isClosed = false,
    super.occupiedBy,
    super.children = const [],
  });

  factory CircleCategoryModel.fromJson(Map<String, dynamic> json) {
    return CircleCategoryModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? json['category_name'] ?? '') as String,
      slug: json['slug'] as String?,
      circleKey: json['circle_key'] as String?,
      level: (json['level'] as num?)?.toInt() ?? 0,
      isClosed: json['is_closed'] == true,
      occupiedBy: json['occupied_by'] is Map<String, dynamic>
          ? json['occupied_by'] as Map<String, dynamic>
          : null,
      children: (json['children'] as List<dynamic>?)
              ?.map((e) => CircleCategoryModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}
