class CircleCategoryEntity {
  final int id;
  final String name;
  final String? slug;
  final String? circleKey;
  final int level;
  final List<CircleCategoryEntity> children;

  CircleCategoryEntity({
    required this.id,
    required this.name,
    this.slug,
    this.circleKey,
    required this.level,
    this.children = const [],
  });
}
